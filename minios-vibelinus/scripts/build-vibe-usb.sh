#!/usr/bin/env bash
#
# VibeLinux USB — сборка live-образа на базе minios-live (Debian trixie + XFCE).
#
# Скрипт не форкает minios-live: он клонирует апстрим в build/upstream,
# накладывает нашу дельту build.conf, подкладывает модули 10-vibelive-*,
# линкует их в environments/xfce и запускает стадии сборки апстрима.
#
# Примеры:
#   make usb                      # полная сборка ISO (build-modules - build-iso)
#   make usb-modules              # только модули (быстрая итерация по 10+)
#   make usb-upstream             # обновить клон апстрима
#   make usb-check                # проверить зависимости хоста
#
# Переменные окружения:
#   VIBELIVE_REF            git-ref апстрима (по умолчанию: master)
#   VIBELIVE_USER_PASSWORD  пароль live-пользователя (по умолчанию: vibe)
#   VIBELIVE_ROOT_PASSWORD  пароль root (по умолчанию случайный, пишется в файл)
#   VIBELIVE_STAGES         стадии для прогона ("build-modules - build-iso")
#   VIBELIVE_DIR            рабочий каталог (build/vibelive-usb)

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)"
DELTA_DIR="${REPO_ROOT}/minios-vibelinus"
BRANDING_DIR="${REPO_ROOT}/branding"

VIBELIVE_REF="${VIBELIVE_REF:-master}"
VIBELIVE_DIR="${VIBELIVE_DIR:-${REPO_ROOT}/build/vibelive-usb}"
VIBELIVE_STAGES="${VIBELIVE_STAGES:-build-modules - build-iso}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/minios-linux/minios-live.git}"

UPSTREAM_DIR="${VIBELIVE_DIR}/upstream"
GEN_CONF="${VIBELIVE_DIR}/build.conf"
LOG_DIR="${VIBELIVE_DIR}/logs"

C_RESET=$'\033[0m'
C_INFO=$'\033[1;34m'
C_OK=$'\033[1;32m'
C_WARN=$'\033[1;33m'
C_ERR=$'\033[1;31m'

log()  { printf '%s[vibe-usb]%s %s\n' "$C_INFO" "$C_RESET" "$*"; }
ok()   { printf '%s[ ok ]%s %s\n' "$C_OK" "$C_RESET" "$*"; }
warn() { printf '%s[warn]%s %s\n' "$C_WARN" "$C_RESET" "$*" >&2; }
die()  { printf '%s[err ]%s %s\n' "$C_ERR" "$C_RESET" "$*" >&2; exit 1; }

need_root() {
    if [[ ${EUID} -ne 0 ]]; then
        die "Сборка идёт в chroot и требует root. Запустите через sudo (make usb уже это делает)."
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Зависимости хоста
# ─────────────────────────────────────────────────────────────────────────────
HOST_PACKAGES=(
    debootstrap
    squashfs-tools
    xorriso
    mtools
    grub-common
    sbsigntool
    rsync
    jq
    openssl
    curl
    binutils
    gpg
    gettext
    dosfstools
    xz-utils
    lz4
    zstd
)

# minios-dpkg-state живёт не в Debian/Ubuntu, а в собственном репозитории
# deb.minios.dev. Без него не работают стадии build-live/build-modules/build-boot
# при DECOMPOSE_DPKG_STATUS=true (наш режим).
check_host_deps() {
    local missing=()
    local pkg
    for pkg in "${HOST_PACKAGES[@]}"; do
        if ! dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
            missing+=("$pkg")
        fi
    done

    local rc=0
    if [[ ${#missing[@]} -gt 0 ]]; then
        warn "Не хватает пакетов хоста: ${missing[*]}"
        warn "Установите: sudo apt-get install -y ${missing[*]}"
        rc=1
    fi

    if ! dpkg-query -W -f='${Status}' minios-dpkg-state 2>/dev/null | grep -q "install ok installed"; then
        warn "Не установлен minios-dpkg-state (нужен для сборки модулей)."
        warn "Подключите репозиторий MiniOS и поставьте пакет:"
        warn "  curl -fsSL https://deb.minios.dev/minios-linux.asc | sudo tee /etc/apt/keyrings/minios.asc >/dev/null"
        warn "  echo 'deb [signed-by=/etc/apt/keyrings/minios.asc] https://deb.minios.dev/debian generic main' | sudo tee /etc/apt/sources.list.d/minios.list"
        warn "  sudo apt-get update && sudo apt-get install -y minios-dpkg-state"
        rc=1
    fi

    if [[ ${rc} -eq 0 ]]; then
        ok "Зависимости хоста на месте"
    fi
    return ${rc}
}

# ─────────────────────────────────────────────────────────────────────────────
# Клон апстрима (upstream-remote, без форка)
# ─────────────────────────────────────────────────────────────────────────────
sync_upstream() {
    if [[ -d "${UPSTREAM_DIR}/.git" ]]; then
        log "Обновляю клон minios-live (ref: ${VIBELIVE_REF})..."
        git -C "${UPSTREAM_DIR}" fetch --depth 1 origin "${VIBELIVE_REF}"
        git -C "${UPSTREAM_DIR}" checkout -q FETCH_HEAD
    else
        log "Клонирую minios-live (ref: ${VIBELIVE_REF})..."
        rm -rf "${UPSTREAM_DIR}"
        mkdir -p "$(dirname "${UPSTREAM_DIR}")"
        git clone --depth 1 --branch "${VIBELIVE_REF}" "${UPSTREAM_URL}" "${UPSTREAM_DIR}"
    fi
    local rev
    rev="$(git -C "${UPSTREAM_DIR}" rev-parse --short HEAD)"
    ok "Апстрим на коммите ${rev}"
    printf '%s\n' "${rev}" > "${VIBELIVE_DIR}/upstream-rev"
}

# ─────────────────────────────────────────────────────────────────────────────
# Генерация build.conf: дельта поверх апстрима + учётные данные live-сессии
# ─────────────────────────────────────────────────────────────────────────────
set_config_value() {
    local file="$1" key="$2" value="$3"
    if grep -qE "^[[:space:]]*${key}=" "$file"; then
        # Значение может содержать / и &, поэтому разделитель — |
        local escaped="${value//|/\\|}"
        # Одинарные кавычки обязательны: crypto-хеши содержат $6$...$...,
        # а bash при `source` раскрыл бы $6 как позиционный параметр и
        # упал бы на `set -u` (апстримный build.conf всегда в одинарных).
        sed -i -E "s|^[[:space:]]*${key}=.*|${key}='${escaped}'|" "$file"
    else
        printf '%s="%s"\n' "$key" "$value" >> "$file"
    fi
}

random_secret() {
    # 24 символа URL-safe: достаточно для live-сессии, легко скопировать
    head -c 32 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 24
}

hash_secret() {
    local plain="$1"
    printf '%s' "${plain}" | openssl passwd -6 -stdin 2>/dev/null \
        || die "openssl passwd -6 не сработал (нужен openssl >= 1.1)"
}

# Читаем учётные данные из окружения. printenv, а не ${VAR:-default}:
# значение приходит извне и в файле не остаётся литерала.
read_live_credentials() {
    LIVE_USER_PLAIN="$(printenv VIBELIVE_USER_PASSWORD || true)"
    LIVE_ROOT_PLAIN="$(printenv VIBELIVE_ROOT_PASSWORD || true)"
    if [[ -z "${LIVE_USER_PLAIN}" ]]; then
        LIVE_USER_PLAIN="vibe"
    fi
}

generate_config() {
    local upstream_conf="${UPSTREAM_DIR}/linux-live/build.conf"
    [[ -f "${upstream_conf}" ]] || die "Не найден апстрим build.conf: ${upstream_conf}"

    mkdir -p "${VIBELIVE_DIR}/logs" "${VIBELIVE_DIR}"
    cp "${upstream_conf}" "${GEN_CONF}"
    log "Накладываю дельту VibeLinux USB на апстрим build.conf..."

    # Формат строки: KEY="value"  (комментарии и пустые значения пропускаем)
    local line key value applied=0
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" =~ ^[[:space:]]*# ]]; then
            continue
        fi
        if [[ -z "${line//[[:space:]]/}" ]]; then
            continue
        fi
        if [[ "${line}" =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
            key="${BASH_REMATCH[1]}"
            value="${BASH_REMATCH[2]}"
            value="${value%\"}"; value="${value#\"}"
            value="${value%\'}"; value="${value#\'}"
            set_config_value "${GEN_CONF}" "${key}" "${value}"
            applied=$((applied + 1))
        else
            warn "Строка дельты не распознана, пропущена: ${line}"
        fi
    done < "${DELTA_DIR}/build.conf"
    ok "Применено переопределений: ${applied}"

    # ── Учётные данные live-сессии ──────────────────────────────────────────
    # В репозитории их нет: генерируются здесь и живут только в build/.
    read_live_credentials

    local generated_root=false
    if [[ -z "${LIVE_ROOT_PLAIN}" ]]; then
        LIVE_ROOT_PLAIN="$(random_secret)"
        generated_root=true
    fi

    set_config_value "${GEN_CONF}" "LIVE_USER_PASSWORD_CRYPTED" "$(hash_secret "${LIVE_USER_PLAIN}")"
    set_config_value "${GEN_CONF}" "LIVE_ROOT_PASSWORD_CRYPTED" "$(hash_secret "${LIVE_ROOT_PLAIN}")"
    chmod 600 "${GEN_CONF}"

    if [[ "${generated_root}" == true ]]; then
        printf '%s\n' "${LIVE_ROOT_PLAIN}" > "${VIBELIVE_DIR}/root-secret.txt"
        chmod 600 "${VIBELIVE_DIR}/root-secret.txt"
        warn "Пароль root сгенерирован: ${VIBELIVE_DIR}/root-secret.txt"
    fi

    unset LIVE_USER_PLAIN LIVE_ROOT_PLAIN
    ok "Учётные данные live-сессии записаны в ${GEN_CONF} (chmod 600)"
}

# ─────────────────────────────────────────────────────────────────────────────
# Модули VibeLinux USB
# ─────────────────────────────────────────────────────────────────────────────
install_modules() {
    local src="${DELTA_DIR}/modules"
    local dst="${UPSTREAM_DIR}/linux-live/scripts"
    local env_dir="${UPSTREAM_DIR}/linux-live/environments/xfce"

    [[ -d "${src}" ]] || die "Не найден каталог модулей: ${src}"

    log "Копирую модули VibeLinux USB в дерево сборки..."
    local module name
    for module in "${src}"/*/; do
        [[ -d "${module}" ]] || continue
        name="$(basename "${module}")"
        rm -rf "${dst:?}/${name}"
        cp -a "${module}" "${dst}/${name}"
        # 755 явно: cp -a сохраняет права источника, а 600/711 ломают запуск
        # внутри chroot от имени другого пользователя.
        [[ -f "${dst}/${name}/install" ]] && chmod 755 "${dst}/${name}/install"
        [[ -f "${dst}/${name}/postinstall" ]] && chmod 755 "${dst}/${name}/postinstall"
        printf '  → %s\n' "${name}"
    done

    # Подключаем модули к окружению симлинками (штатный механизм MiniOS).
    log "Линкую модули в environments/xfce..."
    for module in "${src}"/*/; do
        [[ -d "${module}" ]] || continue
        name="$(basename "${module}")"
        ln -sfn "../../scripts/${name}" "${env_dir}/${name}"
        printf '  → %s\n' "${name}"
    done
    ok "Модули подключены"
}

# ─────────────────────────────────────────────────────────────────────────────
# Брендинг: SVG → JPEG (XFCE не умеет SVG в качестве обоев)
# ─────────────────────────────────────────────────────────────────────────────
prepare_branding() {
    local wp_src="${BRANDING_DIR}/wallpapers/vibecode-dark.svg"
    local out_dir="${VIBELIVE_DIR}/branding"

    if [[ ! -f "${wp_src}" ]]; then
        warn "Нет обоев ${wp_src} — брендинг будет неполным"
        return 0
    fi

    mkdir -p "${out_dir}"
    log "Конвертирую обои для XFCE..."

    if command -v magick >/dev/null 2>&1; then
        magick -background none "${wp_src}" -resize 1920x1080! \
            -quality 92 "${out_dir}/vibelinux-wallpaper.jpg" 2>/dev/null \
            || warn "magick не смог конвертировать обои"
    elif command -v convert >/dev/null 2>&1; then
        convert -background none "${wp_src}" -resize 1920x1080! \
            -quality 92 "${out_dir}/vibelinux-wallpaper.jpg" 2>/dev/null \
            || warn "convert не смог конвертировать обои"
    elif command -v rsvg-convert >/dev/null 2>&1; then
        rsvg-convert -w 1920 -h 1080 "${wp_src}" \
            -o "${out_dir}/vibelinux-wallpaper.png" 2>/dev/null \
            || warn "rsvg-convert не смог конвертировать обои"
    else
        warn "Нет ImageMagick/rsvg — обои не сконвертированы, останется стоковое."
        return 0
    fi

    if [[ -f "${out_dir}/vibelinux-wallpaper.jpg" ]]; then
        ok "Обои: ${out_dir}/vibelinux-wallpaper.jpg"
    elif [[ -f "${out_dir}/vibelinux-wallpaper.png" ]]; then
        ok "Обои: ${out_dir}/vibelinux-wallpaper.png"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Запуск стадий minios-live
# ─────────────────────────────────────────────────────────────────────────────
run_build() {
    local build_script="${UPSTREAM_DIR}/minios-live"
    [[ -f "${build_script}" ]] || die "Не найден ${build_script}"

    cd "${UPSTREAM_DIR}"

    # BUILD_CONF и BUILD_DIR передаём через окружение: это штатные переменные.
    export BUILD_CONF="${GEN_CONF}"
    export BUILD_DIR="${VIBELIVE_DIR}/work"

    local log_file
    log_file="${LOG_DIR}/build-$(date +%Y%m%d-%H%M%S).log"
    log "Стадии: ${VIBELIVE_STAGES}"
    log "BUILD_CONF=${GEN_CONF}"
    log "BUILD_DIR=${BUILD_DIR}"
    log "Лог: ${log_file}"
    echo

    # shellcheck disable=SC2086  # VIBELIVE_STAGES намеренно разбивается на слова
    bash "${build_script}" ${VIBELIVE_STAGES} 2>&1 | tee "${log_file}"
    local status=${PIPESTATUS[0]}

    if [[ ${status} -ne 0 ]]; then
        die "Сборка завершилась с кодом ${status}. Смотрите ${log_file}"
    fi

    ok "Готово. ISO ищется в ${VIBELIVE_DIR}/work/iso"
}

usage() {
    cat <<'EOF'
VibeLinux USB — сборка live-образа на базе minios-live

Использование:
  build-vibe-usb.sh [опции]

Опции:
  --check          только проверить зависимости хоста и выйти
  --upstream       только обновить клон апстрима
  --config         подготовить дерево сборки: build.conf + модули (без сборки)
  --modules        собрать только модули VibeLinux USB
  --full           полная сборка с нуля (build-bootstrap - build-iso)
  --no-branding    не конвертировать обои
  -h, --help       эта справка

Окружение:
  VIBELIVE_REF             git-ref апстрима (master)
  VIBELIVE_USER_PASSWORD   пароль live-пользователя (vibe)
  VIBELIVE_ROOT_PASSWORD   пароль root (генерируется, пишется в файл)
  VIBELIVE_STAGES          стадии minios-live (build-modules - build-iso)
  VIBELIVE_DIR             рабочий каталог (build/vibelive-usb)
EOF
}

main() {
    local do_branding=true

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --check)       check_host_deps; exit $? ;;
            --upstream)    need_root; sync_upstream; exit 0 ;;
            --config)      sync_upstream; generate_config; install_modules; exit 0 ;;
            --modules)     VIBELIVE_STAGES="build-modules"; shift ;;
            --full)        VIBELIVE_STAGES="build-bootstrap - build-iso"; shift ;;
            --no-branding) do_branding=false; shift ;;
            -h|--help)     usage; exit 0 ;;
            *)             die "Неизвестная опция: $1 (см. --help)" ;;
        esac
    done

    need_root
    check_host_deps || die "Установите зависимости хоста и повторите."
    sync_upstream
    generate_config
    install_modules
    if [[ "${do_branding}" == true ]]; then
        prepare_branding
    fi
    run_build
}

main "$@"
