# Changelog

## [Unreleased]

### Added
- **VibeLinux USB — третья редакция: Debian 13 trixie + XFCE на базе [`minios-live`](https://github.com/minios-linux/minios-live)** — портативный live-образ для вайбкодинга с флешки, без установки на диск. Своя линия `minios-vibelinus/`: дельта-`build.conf` (58 переопределений поверх апстримного), обёртка `scripts/build-vibe-usb.sh` (клон апстрима в `build/vibelive-usb/upstream`, наложение дельты, линковка модулей в `environments/xfce`) и четыре модуля:
  - `10-vibelive-base` — `/etc/os-release` как VibeLinux USB, `motd` со шпаргалкой, `vibe-help`, `fastfetch` с конфигом бренда
  - `11-vibelive-dev` — zsh + Oh My Zsh (пиннинг коммита) + starship, kitty (тот же `kitty.conf`, что в Arch), neovim с базовым `init.lua`, eza/bat/fd/rg/fzf/zoxide/btop, git + lazygit + tig
  - `12-vibelive-ai` — 11 CLI-агентов: npm (`claude`, `qwen`, `codex`, `kimi`, `kilo`, `mimo`, `opencode`) и готовые `.deb` из GitHub-релизов (`crush`, `dmsh`, `dmcode`, `dmed`); каждый ставится изолированно — сбой даёт `warning`, а не падение ISO; реестр установленного показывает `vibe-ai`
  - `13-vibelive-branding` — обои VibeLinux вместо стоковых MiniOS во всех `monitorN`, заставка lightdm, раздел «VibeLinux» в меню, `vibe-welcome` (yad/zenity + текстовый fallback)
  - Make-цели: `usb`, `usb-modules`, `usb-full`, `usb-check`, `usb-upstream`, `usb-config`, `usb-clean`
  - Учётные данные live-сессии генерируются при сборке в `build/vibelive-usb/build.conf` (chmod 600), в репозитории их нет

### Changed
- `EDITIONS.md` — три редакции вместо двух; `README.md` — таблица с колонкой USB; `PACKAGES.md` — состав USB-редакции; `roadmap.md` — новая линия в фазе 5

### Notes
- **VibeLinux USB не собирался сквозным прогоном на этом хосте**: нужен root и хостовый пакет `minios-dpkg-state` из `deb.minios.dev`. Проверено статически: `bash -n` по всем скриптам, генерация `build.conf`, линковка модулей, наличие всех 66 имён пакетов в trixie и реальность npm-имён/тегов релизов агентов
- Ollama, PyTorch и Open WebUI в USB-образ не входят: корень live-системы — слой в RAM. Они остаются post-install

### Added (ранее)
- **Freebuff CLI (`freebuff`) в обеих Arch-редакциях** — бесплатный AI coding agent от Codebuff ставится из npm (`npm install -g freebuff`) вместе с остальными предустановленными агентами, попадает в обёртку с кэшем в `/tmp`, в `ai-launcher`, Welcome App и MOTD мини-редакции
- **dmsh / dmcode / dmed в Arch и Arch Minimal тянутся из GitHub-релизов надёжнее** — общий хелпер `fetch_gh_pkg`: сначала api.github.com (с опциональным `GITHUB_TOKEN`), при лимите/недоступности API — тег из редиректа и парсинг `expanded_assets`, затем офлайн-фоллбек `soft/<tool>/`. `-debug`-пакеты отфильтровываются; в мини-редакции dmed теперь ставится Arch-пакетом (как dmsh/dmcode), raw binary остаётся фоллбеком
- **Мини-редакция (Arch, CLI): dmcode и dmsh теперь реально в образе** — `scripts/build/build-vibe-arch-minimal.sh` не тянул эти пакеты, поэтому их не было в ISO, хотя MOTD их рекламирует. Добавлена загрузка Arch-пакетов из GitHub-релизов с офлайн-фоллбэком на `soft/<tool>/`; распаковкой занимается `customize_airootfs.sh` (`pacman -U` в archiso-chroot не работает)
- **Мини-редакция: шрифт консоли подбирается под разрешение** — новый `/usr/local/bin/vibelinux-console-setup` выбирает Unicode-шрифт Terminus по высоте фреймбуфера (600p→18px, 768/800p→20px, 1080p→28px, 1440p+→32px, без фреймбуфера→16px) и применяет его ко всем VT; юнит `vibelinux-console.service` запускается дважды (sysinit + multi-user), т.к. fbcon может сбросить шрифт после инициализации KMS
- **Мини-редакция: мышь в консоли стала устойчивее** — `/usr/local/bin/vibelinux-gpm` + `gpm.service.d/vibelinux.conf`: вместо жёсткого ожидания `/dev/input/mice` и единственного протокола `imps2` (не подходит тачпадам) устройство ожидается до 3 с, а протоколы перебираются (imps2 → synps2 → ps2 → exps2 → ms3)

### Changed
- **Мини-редакция: консоль больше не залочена на 1024x768** — из syslinux (включая PXE) и systemd-boot убран параметр `video=1024x768`, из-за которого фреймбуфер предлагал единственный режим и высокие разрешения были недоступны. Теперь разрешение нативное (KMS/efifb), а читаемость TTY обеспечивает подбор шрифта
- **Мини-редакция: `FONT=ter-v22b` → `ter-u20b`** — в `v`-вариантах Terminus (маппинг xos4) на 512 глифов не хватает ходовых русских букв: А, В, Г, Е, З, К, М, Н, О, Р, С, Т, Х и строчных а, е, к, о, п, р, с, у, х — в UTF-8 консоли они выводились мусором. Маппинг KOI8-U (`ter-u*`) содержит всю кириллицу (64+32), полублоки `█▓▒░` и все двойные рамки `╔═╗║╚╝` (проверено в VM и по таблицам `uni/*.uni` из terminus-font)
- **Мини-редакция: Antigravity/Gemini CLI ставится в `/usr/local/bin`** — установщик клал 221 МБ бинарник `agy` в `/root/.local/bin`, откуда он не виден пользователю `vibe` (мимо PATH) и лишь раздувал образ. Теперь `install.sh -d /usr/local/bin`, остатки `$HOME/.local/bin` удаляются
- **Мини-редакция: MOTD приведён в соответствие с содержимым образа** — добавлены `dmcode` и `agy`, убрано несуществующее имя `gemini`, добавлен блок про консоль (мышь, Alt+Shift, шрифт)

### Fixed
- **Мини-редакция: `vibelinux-console.service` падал на каждом boot** — `setfont ter-v22b` возвращал `kbdtop.c put_font: OSErr` (exit 71), потому что юнит отрабатывал до готовности консоли и высота 22 не проходит на vgacon (для 480 строк годятся только 8/16/20/24/32). Из-за падения первого `ExecStart` пропускался и второй — `loadkeys`. Теперь шрифт и раскладка применяются скриптом с явным `setfont -C /dev/ttyN`, фоллбэком на 16px и гарантированным `exit 0`
- **VibeBSD: свои сборки AI-инструментов в образе** — новый шаг `freebsd-vibebsd/scripts/18-install-soft.sh` (+ цель `make bsd-soft`) ставит в jail все `*.pkg` из каталога `soft/`:
  - `opencode` 0.0.0.20260805 (MIT) — уже был подготовлен, теперь автоматически попадает в образ
  - `dmcode` 0.1.3 (MIT) — терминальный агент на `google/adk-go` + Bubble Tea, собран из исходников на хосте: `GOTOOLCHAIN=auto gmake build-freebsd-amd64`, статический Go, 36 МБ
  - `dmed` 0.8.3 (BSD-3-Clause) — dmEd, редактор кода, где AI-агенты первоклассные участники: `CGO_ENABLED=0 GOOS=freebsd gmake build-freebsd-amd64`, 17 МБ
  - `dmsh` 0.4.0 (MIT) — Direct Model Shell с вшитым llama.cpp: сабмодуль `third_party/llama.cpp` собран cmake-ом (`BUILD_SHARED_LIBS=OFF`, GGML без SIMD-флагов), Go-линковка через CGO. Апстримную сборку пришлось обойти: в `internal/llm/engine_ldflags_cpu.go` есть `linux`/`darwin`/`windows`, но нет `freebsd`, а Makefile ждёт библиотеки в `build/lib` (они лежат в `build/src` и `build/ggml/src`), плюс нужен `-lomp`, а не `-lgomp`
  - Итого ≈120 МБ в jail (≈60 МБ в ISO), шаг идёт последним перед сборкой образа, чтобы clean-фильтры не трогали бинари
  - Шаг сверяет ABI пакета с веткой jail, проверяет регистрацию в БД jail и наличие исполняемого в `/usr/local/bin`; `VIBEBSD_SOFT_OPTIONAL=1` превращает пустой `soft/` в предупреждение
  - `pkg add` требует `-M` (`--accept-missing`): `libc++`/`libcxxrt`/`libexecinfo` приезжают в jail файлами из base-сета и pkg-пакетами не являются, поэтому без `-M` установка `opencode` падала с `Missing shlib libc++.so.1`
  - `soft/` не в git (`.gitignore`): там `README.md` с контрактом пакетов, инструкциями пересборки и `mkfreebsd-pkg.sh` для упаковки бинаря в `.pkg`
- **VibeBSD: замер DE-стеков на каталоге FreeBSD 15** (`pkg install --dry-run` + сумма flatsize): `plasma6-plasma` + konsole/dolphin/kate — 762 пакета / 7726 MiB, `cinnamon` + nemo/mate-terminal — 554 / 6091 MiB. Решено оставить KDE и ужать стек Plasma (см. Changed ниже)

### Changed
- **VibeBSD: из стека KDE Plasma выкинуты `kate` и штатные обои Plasma (минус ~217 МиБ гарантированно, минус ~0.5 ГиБ с `qt6-webengine`)**
  - `kate` убран из `freebsd-vibebsd/packages/desktop.txt` — редактирование в образе закрывают `neovim` и `zed-editor` из `dev.txt`
  - `plasma6-plasma-workspace-wallpapers` (217 МиБ) — жёсткая зависимость `plasma6-plasma`, из списка пакетов её убрать нельзя, поэтому добавлена в `DROP_PATTERNS` шага `16-drop-postinstall.sh` (удаляется через `-f`, как и `rust`/`samba`). Свои обои приходят из `branding/` — шаг 10 копирует их в `/usr/local/share/wallpapers`
  - Поправка к прошлой записи в changelog: `qt6-webengine` (291 МиБ) тянется не `kate`, а `plasma6-kdeplasma-addons` и `plasma6-libksysguard` (проверено `pkg rquery -e '%n = "qt6-webengine"' '%rn'`), поэтому выигрыш от удаления `kate` ограничен его собственными зависимостями, а не 291 МиБ

### Fixed
- **`make` на хосте FreeBSD собирал мусор из путей:** переменная `ПУТЬ` (кириллица) и `$(CURDIR)` — это GNU make, на FreeBSD `make` — это bmake, где `$(CURDIR)` пустой, а имя переменной с не-ASCII не резолвится. Итог: `make bsd` / `make arch` / `make legacy-*` вызывали `/scripts/...` вместо `/home/.../VibeLinux/scripts/...` (в CI не ловилось — там Ubuntu и GNU make). Переменная переименована в `ROOT` и считается как `$(CURDIR)$(.CURDIR)` (работает и в bmake, и в GNU make), `$(shell …)` заменён на `!=` (иначе bmake ругается на строку 46), в определении ОС добавлена ветка `freebsd`
- **VibeBSD: пайплайн сборки ISO на poudriere был нерабочим** (разбор по исходникам poudriere 3.4.8, `share/poudriere/{image,jail}.sh`):
  - `15-install-packages.sh` делал `chroot $JAIL pkg install` — в jail, созданном `poudriere jail -m http`, нет `/usr/bin/pkg` (собирается из base-сета релиза). Статус ошибки маскировался пайпом в `tee` под `set -e`, поэтому шаг «успешно» ничего не ставил. Теперь пакеты ставятся бинарником хоста через `pkg -r vibebsd install` (так же делает сам poudriere), добавлены определение ABI jail по `newvers.sh`, запись `/usr/local/etc/pkg/repos` при его отсутствии, проверка «запрошено ↔ установлено» с ненулевым кодом возврата и починка `Session=` в `sddm.conf` по фактическим `xsessions/plasma*.desktop`
  - `20-build-iso.sh` не передавал `-h vibebsd`, и poudriere подставлял в `/etc/rc.conf` готового образа `hostname="poudriere-image"`, затирая брендинг
  - Шаги `16-slim-rootfs.sh` / `17-drop-postinstall.sh` не вызывались из `make bsd` — образ был тяжелее на ~3.5 ГБ; также их порядок был обратным (утоньшение до удаления тяжёлых пакетов), из-за чего чистилась документация удаляемого rust
  - `16-slim-rootfs.sh`: падал на `set -e`, если каталогов локалей нет (`cd … && [ -d … ] && {…}`); путь Python был зашит как `python3.12`; не вырезались man-страницы; `rm -rf $JAIL/rescue` без проверки mountpoint
  - `15-install-packages.sh` и `16-*` использовали `chroot`/`pkg clean` в jail, где нет `pkg`; `20-build-iso.sh` брал результат через `ls -t *.iso` (мог переименовать ISO из прошлого прогона) и писал в `$PWD/out` в зависимости от текущего каталога
  - `00-setup-poudriere.sh` всегда создавал portstree (2–4 ГБ), которая прототипу не нужна — теперь только при `VIBEBSD_PORTS=1`; «проверка» списков пакетов ничего не проверяла — теперь считает пакеты и отсекает пути вида `category/port`
  - Шаги 16/17 переименованы по порядку: `16-drop-postinstall.sh`, `17-slim-rootfs.sh`; добавлены цели `make bsd-drop`, `make bsd-slim`, `bsd-packages` в `make help`, синхронизированы `docs/VIBEBSD.md`, `freebsd-vibebsd/README.md`, `roadmap.md`
  - `20-build-iso.sh`: добавлен preflight (`boot/kernel/kernel` обязателен для `iso_check`, `boot/loader.efi`, свободное место) и поддержка `VIBEBSD_IMAGE_TYPE=hybridiso` (GPT+ESP — загрузка по UEFI с `dd`-образа на USB)

### Fixed
- **Инкрементальная пересборка ISO молча пропускала новые пакеты** (`php`, `go`, `composer`, `sqlite` в минимальном Arch-профиле не попадали в образ):
  - mkarchiso использует маркеры `_run_once` и проверяет только их наличие, не свежесть
  - Скрипты сборки сохраняли `base._make_packages`, поэтому при изменении `packages.x86_64` `pacstrap` не перезапускался, и ISO собирался со старым набором пакетов
  - Фикс: в `build-vibe-arch-minimal.sh` и `build-vibe-arch.sh` добавлены проверки свежести `packages.x86_64` / `pacman.conf` / `profiledef.sh` — при изменении соответствующий маркер удаляется и шаг выполняется заново

### Fixed
- **KDE Plasma: пропадало оформление окон (нет рамок, кнопок закрытия/сворачивания) в live-сессии и после установки:**
  - Начиная с Plasma 6.7 пакет `kwin` больше не тянет X11-бэкенд транзитивно, а `kwin-x11` (содержит `/usr/bin/kwin_x11`) в `packages.x86_64` не был указан
  - Без `kwin_x11` сессия `plasma-x11` стартует без оконного менеджера → окна без декораций
  - Фикс: `kwin-x11` добавлен в `archiso-vibelinux/packages.x86_64`

### Changed
- **nlsh переименован в dmsh** (апстрим: `github.com/dedomorozoff/dmsh`, v0.2.6+)
  - Бинарник: `nlsh` → `dmsh` (`/usr/bin/dmsh`), конфиг: `~/.config/nlsh/` → `~/.config/dmsh/`
  - Скрипты сборки (`build-vibe-arch.sh`, legacy `build-iso.sh`) и `customize_airootfs.sh`
    переведены на новые URL релизов, имена пакетов (`.pkg.tar.zst` / `.deb`) и ассеты
  - Локальный офлайн-фолбэк: `soft/nlsh/` → `soft/dmsh/`; ярлыки и иконка — `dmsh.desktop` / `dmsh.svg`

### Added
- **Arch ISO — AI-агенты предустановлены в образ** (решает проблему «AI не ставится в live-сессии»):
  - Все CLI-агенты запечены в squashfs на этапе сборки: opencode (pacman), qwen-code, Claude Code, Codex, Kilo, MiMo, Continue, Kimi (npm global), Crush (нативный бинарник из GitHub-релизов) — работают и в live, и на установленной системе, без root и без доустановки
  - `ollama` **намеренно не входит в ISO** (пакет ~500 МБ и всё равно нужен диск под модели) — ставится post-install: `install-ollama` / `ai-install`; systemd-сервис включается этим скриптом
  - `pipx` добавлен в `packages.x86_64`
  - Скрипты `scripts/ai/*` копируются в образ на `/opt/vibecode/scripts/ai` (`build-vibe-arch.sh`) — после установки на диск доступен `sudo /opt/vibecode/scripts/ai/setup-ai-stack.sh`
- **Live-сессия осведомлена о RAM-оверлее:**
  - `ai-install` показывает статус предустановленных агентов, свободное место на `/` и направляет тяжёлые установки (ollama / WebUI / ComfyUI / Python-стек) на установленную систему
  - `install-ollama`, `ai-setup`, `setup-ai-stack.sh`, `install-ollama-models.sh` блокируются в live-сессии (корень — RAM) с понятным объяснением
  - `install-cursor` / `install-kiro` получили live-guard
- **VibeBSD (экспериментальная FreeBSD-редакция):** `freebsd-vibebsd/`
  - Пакетные списки base/desktop/dev/ai для FreeBSD pkg (проверены по FreshPorts)
  - Пайплайн сборки ISO на Poudriere (jail → кастомизация → `poudriere image -t iso`)
  - Кастомизация: брендинг, пользователь `vibebsd` (SDDM autologin), rc.conf (dbus/sddm/ollama)
  - Конфиги Zsh/Starship/Kitty, адаптированные под FreeBSD (`/usr/local`, Podman-алиасы)
  - Пост-установочный AI-стек без Docker (`uv`, Open WebUI, ComfyUI) — `scripts/setup-ai.sh`
  - Makefile-цели: `make bsd`, `bsd-setup`, `bsd-customize`, `bsd-packages`, `bsd-drop`, `bsd-slim`, `bsd-build`
  - Документация: `freebsd-vibebsd/README.md`, `docs/VIBEBSD.md`, раздел в `roadmap.md`

### Changed
- **Основная редакция — Arch Linux + KDE Plasma 6:**
  - Профиль `archiso-vibelinux/` (`make arch`, `scripts/build/build-vibe-arch.sh`)
  - Ubuntu-редакции (Full / Minimal / Lite) переведены в статус legacy
  - Обновлена документация: `AGENTS.md`, `PROJECT_OVERVIEW.md`, `BUILD-INSTRUCTIONS.md`, `EDITIONS.md`, `PACKAGES.md`, `docs/`
- **nlsh берётся из GitHub-релизов** (`github.com/dedomorozoff/nlsh`, `releases/latest`)
  - Arch: `build-vibe-arch.sh` скачивает свежий `.pkg.tar.zst` (v0.2.5+) в airootfs,
    `customize_airootfs.sh` ставит его через `pacman -U` (логика не изменилась)
  - Ubuntu (legacy Full ISO): `.deb` из релиза ставится через `dpkg -i` в chroot
  - Офлайн-фолбэки сохранены: локальный пакет/бинарник из `soft/nlsh/`
    (иконка и .desktop по-прежнему только оттуда — в релизах их нет)

### Fixed
- **AI Launcher не запускался с рабочего стола (работал только из терминала):**
  - Причина: в ISO отсутствовал `kdialog` — лаунчер проваливался в терминальное
    select-меню, а при запуске с ярлыка stdin = /dev/null, select молча читал EOF
    и скрипт выходил, не показав ничего
  - `kdialog` добавлен в `packages.x86_64`
  - Лаунчер стал устойчивым: если диалога нет, а stdin — не TTY,
    он перезапускает сам себя в `konsole --hold` (меню видно в любом случае);
    «агенты не найдены» тоже показываются в терминале, а не пропадают
  - `Exec` в `AI-Launcher.desktop` переведён на абсолютный путь
    `/usr/local/bin/ai-launcher`
- **AI Launcher:** меню стало циклическим — после выхода агента возвращается
  к выбору, а не завершается (выход — «Выход» или Ctrl+D)
  - Агент запускается прямо в текущем терминале, без вложенного `konsole`
    (исчезает и предупреждение профиля из этого пути)
  - Запуск с ярлыка: kdialog-выбор → `konsole` с сразу запущенным агентом,
    после его выхода в том же окне открывается меню
  - Обработан EOF/Ctrl+D в меню (раньше был бы busy-loop на пустом stdin)
- **Konsole:** убран `Parent=FALLBACK` из `VibeLinux.profile` — Konsole писала
  «Profile "VibeLinux" has an invalid parent "FALLBACK"» при каждом запуске
- **Crush (EACCES):** отказались от npm-пакета `@charmland/crush` — при первом
  запуске он качает нативный бинарник в глобальный node_modules
  (`/usr/lib/node_modules`), и у обычного пользователя падает
  «permission denied, mkdir .../bin»
  - Теперь crush ставится напрямую из GitHub-релизов
    (`charmbracelet/crush`, статический Go-бинарник, node не нужен):
    в ISO на этапе сборки и в `scripts/ai/install-crush.sh` (post-install)
- **Arch ISO (mkinitcpio):** Убран хук `autodetect` из `mkinitcpio.conf` во всех местах
  - Помимо `airootfs/etc/mkinitcpio.conf`, исправлен heredoc, который
    `customize_airootfs.sh` принудительно перезаписывал с `autodetect`
    во время сборки (именно он реально попадал в initramfs — генерация
    происходит на этапе pacstrap, до копирования airootfs-оверлея профиля)
  - `autodetect` урезал модули под железо машины сборки: без оптического привода на хосте
    из initramfs выпадал `sr_mod`, и live-ISO не могло загрузиться с виртуального CD/DVD
    в VirtualBox
  - Теперь, как в официальном archiso (releng), в initramfs попадают все драйверы
- **Arch ISO (mkinitcpio):** `COMPRESSION_OPTIONS=(-19)` → `(-15)` для initramfs
  - Приведено в соответствие со squashfs-политикой профиля (`-15` в `profiledef.sh`)
  - Сборка initramfs быстрее, выигрыш в размере от `-19` минимален

### Added
- **Russian Language Support:** Полная поддержка русского языка во всей системе
  - Языковые пакеты: language-pack-ru, language-pack-gnome-ru, kde-l10n-ru
  - Локаль ru_RU.UTF-8 по умолчанию
  - Раскладка клавиатуры RU/US с переключением по Alt+Shift
  - Русская локаль в KDE Plasma, терминале и всех приложениях
  - Шрифты с поддержкой кириллицы (Noto CJK, Noto Color Emoji)
- **nlsh (Natural Language Shell):** Локальный AI-ассистент для управления системой
  - Бинарник из `soft/nlsh/` встроен в ISO
  - Ярлык на рабочем столе KDE Plasma
  - Команды: `nlsh ask`, `nlsh run`, `nlsh repl`, `nlsh info`
  - Работает с локальными LLM через llama.cpp (без облака)

### Fixed
- **Minimal ISO:** Убран параметр `init=/lib/systemd/systemd` из GRUB-конфига live-образа
  - Этот параметр конфликтовал с casper и вызывал kernel panic (`exitcode=0x00000100`)
  - Теперь casper сам управляет init-процессом через `/lib/casper/casper-init`
- **Minimal ISO:** Добавлен режим отладки (Debug mode) в GRUB
  - Включает подробное логирование systemd для диагностики
- **Minimal ISO:** Обновлены зависимости в minimal-packages.sh
  - `live-tools` → `live-config`, `live-config-doc` (актуально для Ubuntu 24.04)
  - Добавлен `squashfs-tools` для работы с SquashFS

### Added
- **Docs:** Создан `docs/MINIMAL-DEBUG.md` — полное руководство по отладке kernel panic
  - Диагностика причин и решений
  - Чек-лист перед сборкой
  - Команды для проверки chroot и ISO
  - Примеры запуска в QEMU с отладочными параметрами

**Core OS:**
- Настройка GRUB и Plymouth с брендингом VibeCode OS
- Скрипт `setup-bootloader.sh` для кастомизации загрузчика
- Базовая система на Ubuntu 24.04 LTS + KDE Plasma (legacy-редакция)

**Dev Stack:**
- Полная установка dev-окружения через `setup-dev-env.sh`
- Zsh + Oh My Zsh + Starship
- Kitty терминал
- Языки: Python (pyenv 3.11/3.12), Node.js (nvm v0.40.4), Rust, Go, Java 21 LTS
- Редакторы: VSCodium, Neovim (AstroNvim), Zed
- Docker, Git, lazygit

**AI Stack:**
- Ollama для локальных LLM
- Open WebUI (веб-интерфейс на порту 3000)
- ai-chat — интерактивный терминальный чат
- Python AI окружение: PyTorch, Transformers, LangChain, LlamaIndex
- ComfyUI для Stable Diffusion
- Модели: llama3.2, codellama, qwen2.5-coder
- Агрегирующий скрипт `setup-ai-stack.sh`

**Documentation:**
- Обновлён DEVSTACK.md с конкретными версиями
- Обновлён AI-STACK.md с требованиями по ресурсам
- README для scripts/ai
- Обновлён главный README.md
- **NEW:** DEBUG-LIVE-ISO.md — руководство по отладке kernel panic

### Changed
- nvm обновлён до v0.40.4
- Модели Ollama обновлены до актуальных версий
- ai-chat получил интерактивный режим с командами

### Fixed

**Critical: Kernel Panic Fix (commit 2026-03-26)**

Исправлена критическая ошибка "Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100":

1. **scripts/base/base-packages.sh:**
   - ✅ Добавлены пакеты `systemd` и `systemd-sysv` (явное указание)
   - ✅ Добавлен `live-tools` для live-сессии

2. **scripts/base/minimal-packages.sh:**
   - ✅ Добавлены пакеты `systemd` и `live-tools`

3. **scripts/build-iso.sh:**
   - ✅ Добавлен параметр `init=/lib/systemd/systemd` в GRUB конфигурацию (все menuentry)
   - ✅ Добавлена проверка systemd и `/sbin/init` после установки пакетов
   - ✅ Автоматическое создание symlink `/sbin/init` → `/lib/systemd/systemd`

4. **scripts/build-minimal-iso.sh:**
   - ✅ Добавлен параметр `init=/lib/systemd/systemd` в GRUB конфигурацию
   - ✅ Добавлена проверка systemd и `/sbin/init` после установки пакетов

5. **scripts/desktop/install-kde.sh:**
   - ✅ Использован флаг `--important` для `apt-get autoremove` (защита критических пакетов)
   - ✅ Добавлена проверка systemd после `autoremove`
   - ✅ Восстановление symlink `/sbin/init` при необходимости

6. **scripts/base/cleanup.sh:**
   - ✅ Удалён опасный `apt-get autoremove` (может удалить systemd)
   - ✅ Добавлена проверка systemd в конце скрипта

**Причина проблемы:**
- Ubuntu 24.04 использует systemd как init-систему (PID 1)
- Без явного указания `systemd` в пакетах, он мог не установиться
- `apt-get autoremove` удалял systemd, считая его "ненужным"
- Без параметра `init=/lib/systemd/systemd` casper не мог найти init-процесс

**Решение:**
- Явная установка `systemd` и `systemd-sysv` во всех сценариях
- Защита от `autoremove` с флагом `--important`
- Явное указание `init=` в параметрах ядра GRUB
- Проверка и восстановление symlink `/sbin/init`

## [0.1.0-alpha] - TBD

Первый альфа-релиз VibeCode OS
