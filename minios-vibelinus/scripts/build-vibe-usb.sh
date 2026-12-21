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
# Имя каталога на носителе и префикс ISO. Должно совпадать с LIVEKITNAME
# в build.conf: от него зависит путь к GRUB-префиксу.
LIVEKIT_NAME="${LIVEKIT_NAME:-vibelinux}"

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
    else
        # minios-live 6.0.5 требует >= 12.2.0; 12.1.0 проходит --check,
        # но валит сборку уже после bootstrap. Ловим заранее.
        local state_ver
        state_ver="$(dpkg-query -W -f='${Version}' minios-dpkg-state 2>/dev/null || true)"
        if [[ -n "${state_ver}" ]] && ! dpkg --compare-versions "${state_ver}" ge 12.2.0; then
            warn "minios-dpkg-state ${state_ver} устарел: нужен >= 12.2.0"
            warn "  curl -fsSL -o /tmp/minios-dpkg-state_12.2.0_amd64.deb \\"
            warn "    https://deb.minios.dev/debian/pool/main/m/minios-live-config/minios-dpkg-state_12.2.0_amd64.deb"
            warn "  sudo apt install -y /tmp/minios-dpkg-state_12.2.0_amd64.deb"
            rc=1
        fi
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
        # Патчи этого скрипта и скопированные модули живут в рабочем дереве
        # клона. Перед новым прогоном сбрасываем их: иначе checkout падает
        # на «локальные изменения будут перезаписаны», а патчи применяются
        # поверх уже пропатченного файла (ломая идемпотентность).
        git -C "${UPSTREAM_DIR}" reset --hard -q FETCH_HEAD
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
# Патч апстрима: LIVEKITNAME в EFI-конфигах
# ─────────────────────────────────────────────────────────────────────────────
# В minioslib пути к GRUB –префиксу и теме захардкожены как /minios/...
# (строки ~2909, ~3912, ~4114), хотя каталог на носителе называется
# ${LIVEKITNAME}. При LIVEKITNAME≠minios GRUB не находит prefix —
# UEFI уходит в console GRUB. BIOS-граб по той же причине.
#
# Патчим с сохранением идемпотентности: повторный запуск не плодит изменений.
patch_upstream_bootnames() {
    local lib="${UPSTREAM_DIR}/linux-live/minioslib"
    [[ -f "${lib}" ]] || die "Не найден ${lib}"

    local kit="${LIVEKIT_NAME:-vibelinux}"
    if [[ "${kit}" == "minios" ]]; then
        ok "LIVEKITNAME=minios — патч EFI-путей не нужен"
        return 0
    fi

    if ! grep -q "/minios/boot/" "${lib}" 2>/dev/null; then
        ok "EFI-пути уже указывают на /${kit}/"
        return 0
    fi

    log "Патчу EFI-пути в minioslib: /minios/ → /${kit}/"
    sed -i "s|/minios/boot/grub|/${kit}/boot/grub|g" "${lib}"
    # Логотип в меню GRUB: условная проверка /minios/boot/bootlogo791.png
    # не сработает при другом LIVEKITNAME — картинка молча не загрузится.
    sed -i "s|/minios/boot/bootlogo|/${kit}/boot/bootlogo|g" "${lib}"
    # Строки меню/брендинг в генераторе GRUB/SYSLINUX.
    sed -i \
        -e 's|local RESUME="Start MiniOS"|local RESUME="Start VibeLinux"|g' \
        -e 's|local AUTOBOOT="Starting MiniOS in # second{,s} ..."|local AUTOBOOT="Starting VibeLinux in # second{,s} ..."|g' \
        -e 's|set OS=\$"MiniOS"|set OS=\$\"VibeLinux\"|g' \
        -e 's|set resume=\$"Start MiniOS"|set resume=\$"Start VibeLinux"|g' \
        -e 's|menuentry "Start MiniOS"|menuentry "Start VibeLinux"|g' \
        "${lib}"

    # Тема GRUB: desktop-image захардкожен на /minios/boot/bootlogo791.png.
    local theme_dir="${UPSTREAM_DIR}/linux-live/bootfiles/boot/grub/minios-theme"
    if [[ -d "${theme_dir}" ]]; then
        sed -i "s|/minios/boot/bootlogo|/${kit}/boot/bootlogo|g" "${theme_dir}"/theme*.txt 2>/dev/null || true
    fi

    local left
    left=$(grep -c "/minios/boot/" "${lib}" || true)
    if [[ "${left}" != "0" ]]; then
        warn "Осталось ${left} упоминаний /minios/boot/grub — проверьте minioslib"
    fi
    ok "EFI-пути исправлены на /${kit}/"
}

# ─────────────────────────────────────────────────────────────────────────────
# Патч апстрима: EFI-образ терял grubx64.efi
# ─────────────────────────────────────────────────────────────────────────────
# efi_image_fits() в minioslib глотает ошибку mcopy (>/dev/null), поэтому
# образ, в который файл НЕ влез, считается валидным. Итог: в efi.img есть
# bootx64.efi (shim) и grubia32.efi, но нет grubx64.efi — shim не находит
# загрузчик, и UEFI уходит в console GRUB.
#
# Патчим: после mcopy проверяем, что все исходные файлы реально в образе.
patch_upstream_efi_fits() {
    local lib="${UPSTREAM_DIR}/linux-live/minioslib"
    [[ -f "${lib}" ]] || die "Не найден ${lib}"

    if grep -q "vibelive-efi-check" "${lib}" 2>/dev/null; then
        ok "Патч EFI-образа уже применён"
        return 0
    fi

    log "Патчу efi_image_fits: проверка, что все файлы попали в образ"

    # Заменяем тело функции на версию с явной верификацией.
    python3 - "${lib}" <<'PYEOF'
import sys, pathlib
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''    rm -f "${IMAGE}"
    truncate -s "$((SECTORS * 512))" "${IMAGE}" || return 1
    mformat -i "${IMAGE}" :: >/dev/null 2>&1 || return 1
    mcopy -s -i "${IMAGE}" "${SOURCE}" ::/ >/dev/null 2>&1
}'''
new = '''    local f rel
    rm -f "${IMAGE}"
    truncate -s "$((SECTORS * 512))" "${IMAGE}" || return 1
    mformat -i "${IMAGE}" :: >/dev/null 2>&1 || return 1
    # vibelive-efi-check: mcopy может молча упасть на нехватке места —
    # поэтому проверяем, что каждый файл источника реально есть в образе.
    # mcopy -s копирует каталог SOURCE в корень под его именем:
    # SOURCE/EFI бoot/x → ::/EFI/boot/x. Проверка идёт по ::/EFI/<rel>;
    # mdir для файлов возвращает 1 даже при наличии — используем mtype.
    mcopy -s -i "${IMAGE}" "${SOURCE}" ::/ >/dev/null 2>&1
    while IFS= read -r -d '' f; do
        rel="${f#${SOURCE}/}"
        mtype -i "${IMAGE}" "::/EFI/${rel}" >/dev/null 2>&1 || return 1
    done < <(find "${SOURCE}" -type f -print0)
    return 0
}'''
if old not in t:
    print("MISS")
    sys.exit(1)
t = t.replace(old, new, 1)
p.write_text(t)
print("PATCHED")
PYEOF

    if grep -q "vibelive-efi-check" "${lib}"; then
        ok "Патч EFI-образа применён"
    else
        warn "Не удалось пропатчить efi_image_fits — UEFI может не грузиться"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Патч апстрима: LIVEKITNAME в initramfs и syslinux
# ─────────────────────────────────────────────────────────────────────────────
# Помимо путей GRUB (см. patch_upstream_bootnames), имя каталога зашито ещё
# в двух местах, из-за чего образ с LIVEKITNAME≠minios не загружается:
#
#  1. initramfs/dracut-mos/90minios/minios-init: LIVEKITNAME="minios" —
#     initramfs ищет squashfs в /minios и падает «Looking for MiniOS data».
#  2. ISOLINUX 6.03 ищет ldlinux.c32 и конфиг по абсолютному пути от корня
#     ISO, а не рядом с isolinux.bin — при раскладке /<name>/boot/syslinux/
#     это не работает. Обход: кладём копии в корень ISO после build-boot
#     (см. patch_iso_root_syslinux).
patch_upstream_livekitname() {
    local init_file="${UPSTREAM_DIR}/linux-live/initramfs/dracut-mos/90minios/minios-init"
    local kit="${LIVEKIT_NAME:-vibelinux}"

    if [[ "${kit}" == "minios" ]]; then
        return 0
    fi
    if [[ ! -f "${init_file}" ]]; then
        warn "Не найден ${init_file} — initramfs может искать /minios"
        return 0
    fi
    if grep -q "LIVEKITNAME=\"${kit}\"" "${init_file}" 2>/dev/null; then
        ok "initramfs уже знает /${kit}"
        return 0
    fi

    log "Патчу initramfs: LIVEKITNAME=minios → ${kit}"
    sed -i "s|^LIVEKITNAME=\"minios\"|LIVEKITNAME=\"${kit}\"|" "${init_file}"

    if grep -q "LIVEKITNAME=\"${kit}\"" "${init_file}"; then
        ok "initramfs ищет /${kit}"
    else
        warn "Не удалось пропатчить LIVEKITNAME в initramfs"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Принудительный overlayfs вместо AUFS
# ─────────────────────────────────────────────────────────────────────────────
# initramfs по умолчанию выбирает AUFS, если модуль загрузился. На наших
# сборках (1.5 ГБ в 10 слоях) `mount -o remount,add:...` на aufs зависает на
# «Adding bundles to union» — CPU уходит в 0%, загрузка не продолжается.
# OverlayFS штатно поддерживается (union=overlayfs) и не требует DKMS.
#
# Добавляем union=overlayfs в DEFAULT_SETTINGS апстрима: все пункты меню
# (resume/setup/ask/live) получают его автоматически.
patch_upstream_union_overlayfs() {
    local lib="${UPSTREAM_DIR}/linux-live/minioslib"
    [[ -f "${lib}" ]] || die "Не найден ${lib}"

    if grep -q "union=overlayfs" "${lib}" 2>/dev/null; then
        ok "union=overlayfs уже прописан"
        return 0
    fi

    log "Патчу DEFAULT_SETTINGS: добавляю union=overlayfs"
    # Строка 2267 в апстриме: DEFAULT_SETTINGS="boot=live ... biosdevname=0"
    sed -i -E 's|(DEFAULT_SETTINGS="boot=live[^"]*biosdevname=0)"|\1 union=overlayfs"|' "${lib}"
    # serial-getty@ttyS0 без реального устройства висит в ожидании и тормозит
    # весь boot — маскируем его через systemd.mask в командной строке.
    sed -i -E 's|union=overlayfs"|union=overlayfs systemd.mask=serial-getty@ttyS0.service"|g' "${lib}"
    # quiet скрывает все сообщения systemd — без него видно, на каком юните
    # загрузка встала. Убираем из BOOT_SETTINGS.
    sed -i -E 's|^    BOOT_SETTINGS="quiet"|    BOOT_SETTINGS=""|' "${lib}"
    # live-config.debug включает трассировку компонентов: видно, на каком
    # из 43 скриптов зависает Type=oneshot live-config.service.
    # В апстриме строка: LIVE_CONFIG_CMDLINE="components nottyautologin"
    sed -i -E 's|^LIVE_CONFIG_CMDLINE="components nottyautologin"|LIVE_CONFIG_CMDLINE="debug components nottyautologin"|' "${lib}" 2>/dev/null || true
    # и на случай второго вхождения с SERIAL_CONSOLE
    sed -i -E 's|(DEFAULT_SETTINGS="\$\{DEFAULT_SETTINGS\} console=tty0[^"]*)"|\1 union=overlayfs"|' "${lib}"

    if grep -q "union=overlayfs" "${lib}"; then
        ok "overlayfs включён в командную строку ядра"
    else
        warn "Не удалось добавить union=overlayfs — загрузка может зависнуть на AUFS"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Обход BIOS-загрузки: syslinux-файлы в корне дерева ISO
# ─────────────────────────────────────────────────────────────────────────────
# ISOLINUX 6.03 (в отличие от более новых) ищет ldlinux.c32 и конфиг от корня
# носителя, а апстрим кладёт их в /<LIVEKITNAME>/boot/syslinux/. При
# LIVEKITNAME=minios это работает только потому, что MiniOS патчит
# isolinux.bin под свой путь. Мы вместо патча .bin дублируем файлы в корень:
# ISOLINUX находит их там, ядро/initrd берутся по полным путям из конфига.
#
# Это добавляет ~0.5 МБ в ISO и не трогает остальное дерево.
patch_iso_root_syslinux() {
    local work="${VIBELIVE_DIR}/work/trixie-standard-amd64"
    local img="${work}/image"
    local src="${img}/${LIVEKIT_NAME}/boot/syslinux"

    if [[ ! -d "${src}" ]]; then
        warn "Нет ${src} — пропускаю дублирование syslinux"
        return 0
    fi

    log "Кладу syslinux-файлы в корень дерева ISO (обход BIOS)"

    local f copied=0
    for f in ldlinux.c32 libcom32.c32 libutil.c32 menu.c32 minios-menu.c32; do
        if [[ -f "${src}/${f}" ]]; then
            cp -f "${src}/${f}" "${img}/${f}"
            copied=$((copied + 1))
        fi
    done

    # Конфиг: ISOLINUX ищет isolinux.cfg/syslinux.cfg в корне.
    # Берём multilang-вариант и чиним относительные пути к логотипу.
    if [[ -f "${src}/syslinux.multilang.cfg" ]]; then
        sed 's|\.\./bootlogo|'"${LIVEKIT_NAME}"'/boot/bootlogo|g' \
            "${src}/syslinux.multilang.cfg" > "${img}/isolinux.cfg"
        copied=$((copied + 1))
    fi

    # Шрифт и переводы: конфиг ссылается на fonts/ и lang/ относительно себя.
    for d in fonts lang help; do
        if [[ -d "${src}/${d}" ]]; then
            cp -a "${src}/${d}" "${img}/${d}"
            copied=$((copied + 1))
        fi
    done

    ok "В корень ISO выложено файлов/каталогов: ${copied}"
}

# ─────────────────────────────────────────────────────────────────────────────
# Патч апстрима: зависание на boot_console_mirror_stop
# ─────────────────────────────────────────────────────────────────────────────
# boot_console_mirror_start запускает `tee FIFO` в фоне и делает
# exec >FIFO. В stop делается `wait $PID`, но tee никогда не получает EOF:
# FIFO остаётся открыт на запись самим шеллом. Результат — вечный wait:
# экран замирает на «Initramfs done, starting MiniOS», CPU 0%.
#
# Проявляется, когда в cmdline НЕТ пары `console=tty0 console=ttyS0,`:
# тогда срабатывает ветка `*)` без ttyS0. У нас её и нет.
#
# Патч: в stop не ждём tee (kill + wait с таймаутом через kill -0),
# лог initrd в этом случае теряется — не критично для загрузки.
patch_upstream_console_mirror() {
    local lib="${UPSTREAM_DIR}/linux-live/initramfs/livekit-mos/lib/livekitlib"
    [[ -f "${lib}" ]] || die "Не найден ${lib}"

    if grep -q "vibelive-no-wait" "${lib}" 2>/dev/null; then
        ok "Патч console-mirror уже применён"
        return 0
    fi

    log "Патчу boot_console_mirror_stop: убираю вечный wait на tee"

    python3 - "${lib}" <<'PYEOF'
import sys, pathlib
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''   exec 1>&7 2>&8
   exec 7>&- 8>&-
   wait "$BOOT_CONSOLE_MIRROR_PID"
   rm -f "$BOOT_CONSOLE_MIRROR_FIFO"'''
new = '''   exec 1>&7 2>&8
   exec 7>&- 8>&-
   # vibelive-no-wait: tee на FIFO не получает EOF, wait вешается навсегда.
   # Убиваем его по PID и не ждём.
   kill "$BOOT_CONSOLE_MIRROR_PID" 2>/dev/null || true
   wait "$BOOT_CONSOLE_MIRROR_PID" 2>/dev/null || true
   rm -f "$BOOT_CONSOLE_MIRROR_FIFO"'''
if old not in t:
    print("MISS")
    sys.exit(1)
t = t.replace(old, new, 1)
p.write_text(t)
print("PATCHED")
PYEOF

    if grep -q "vibelive-no-wait" "${lib}"; then
        ok "Зеркалирование консоли больше не блокирует загрузку"
    else
        warn "Не удалось пропатчить console-mirror"
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Патч апстрима: наш mount-хук должен идти ПОСЛЕ стандартного
# ─────────────────────────────────────────────────────────────────────────────
# module-setup.sh регистрирует minios-mount-root.sh с приоритетом 30:
#   inst_hook mount 30 "$moddir/minios-mount-root.sh"
#
# dracut выполняет mount-хуки по порядку (30 → 99). Стандартный
# 99-mount-root.sh переопределяет mount_root() и пытается монтировать
# root= — у live-системы его нет, поэтому он размонтирует наш уже
# готовый overlay. Итог: /sysroot не смонтирован, dracut крутит
# цикл до 20 итераций — визуально «Initramfs done, starting MiniOS»
# и тишина навсегда.
#
# Поднимаем приоритет до 99, чтобы наш хук шёл последним и его
# результат не был затрёт стандартным.
patch_upstream_mount_hook_order() {
    local mod="${UPSTREAM_DIR}/linux-live/initramfs/dracut-mos/90minios/module-setup.sh"
    [[ -f "${mod}" ]] || die "Не найден ${mod}"

    if grep -q "inst_hook mount 99" "${mod}" 2>/dev/null; then
        ok "mount-хук уже идёт последним"
        return 0
    fi

    log "Патчу module-setup.sh: mount-хук 30 → 99"
    sed -i 's|inst_hook mount 30 "$moddir/minios-mount-root.sh"|inst_hook mount 99 "$moddir/minios-mount-root.sh"|' "${mod}"

    if grep -q "inst_hook mount 99" "${mod}"; then
        ok "mount-хук выполняется после стандартного"
    else
        warn "Не удалось поменять приоритет mount-хука"
    fi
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

    local run_stage
    run_stage() {
        local stages="$1"
        log "→ ${stages}"
        # shellcheck disable=SC2086  # стадии намеренно разбиваются на слова
        bash "${build_script}" ${stages} 2>&1 | tee -a "${log_file}"
        local st=${PIPESTATUS[0]}
        if [[ ${st} -ne 0 ]]; then
            die "Стадия '${stages}' завершилась с кодом ${st}. Смотрите ${log_file}"
        fi
    }

    # Между build-boot и build-iso нужно выложить syslinux-файлы в корень
    # дерева ISO (обход ISOLINUX 6.03). Если ISO собирается в этом же
    # прогоне, отрезаем build-iso, выполняем предыдущие стадии, патчим
    # дерево image/, затем собираем ISO отдельно.
    #
    # Нельзя полагаться на наличие build-boot в строке стадий: полный
    # прогон обычно задаётся диапазоном "build-bootstrap - build-iso",
    # где build-boot выполняется внутри диапазона, но токена нет.
    if [[ "${VIBELIVE_STAGES}" =~ (^|[[:space:]])build-iso([[:space:]]|$) ]]; then
        local before_iso
        before_iso="${VIBELIVE_STAGES%%build-iso*}"
        before_iso="${before_iso% - }"
        before_iso="${before_iso% }"
        before_iso="${before_iso#- }"
        before_iso="${before_iso#-}"
        if [[ -n "${before_iso//[[:space:]]/}" ]]; then
            run_stage "${before_iso}"
        fi
        patch_iso_root_syslinux
        run_stage "build-iso"
    else
        run_stage "${VIBELIVE_STAGES}"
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
            --config)      sync_upstream; patch_upstream_bootnames; patch_upstream_efi_fits; patch_upstream_livekitname; patch_upstream_union_overlayfs; patch_upstream_console_mirror; patch_upstream_mount_hook_order; generate_config; install_modules; exit 0 ;;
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
    patch_upstream_bootnames
    patch_upstream_efi_fits
    patch_upstream_livekitname
    patch_upstream_union_overlayfs
    patch_upstream_console_mirror
    patch_upstream_mount_hook_order
    generate_config
    install_modules
    if [[ "${do_branding}" == true ]]; then
        prepare_branding
    fi
    run_build
}

main "$@"
