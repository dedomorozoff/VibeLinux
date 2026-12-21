# VibeLinux USB — портативная редакция на базе MiniOS

Live-образ **Debian 13 trixie + XFCE** для вайбкодинга прямо с флешки:
dev-стек, CLI AI-агенты и брендинг VibeLinux «из коробки».

> Статус: **экспериментальная / кривая**. Каркас и модули есть, но сквозная
> сборка minios-live пока не отлажена до конца (зависимости хоста,
> особенности загрузчика/`LIVEKITNAME`, поведение в QEMU/на железе). Перед
> релизом нужен полный прогон `make usb` на Debian/Ubuntu-хосте с root и
> пакетами minios-live.

---

## Зачем ещё одна редакция

| | Arch (основная) | Ubuntu (legacy) | **USB (эта)** |
|---|---|---|---|
| База | Arch rolling | Ubuntu 24.04 | **Debian 13 trixie** |
| DE | KDE Plasma 6 | KDE Plasma | **XFCE** |
| Размер ISO | ~3–4 ГБ | ~3 ГБ | **~1.6–2 ГБ** |
| Установка на диск | Calamares | Ubiquity | **отдельный minios-installer** |
| Главный сценарий | рабочая станция | рабочая станция | **флешка: чужая машина, ремонт, демо** |
| Персистентность | — | — | **раздел `changes/` на носителе** |

USB-редакция не заменяет Arch-линию. Она закрывает другой сценарий: прийти
со своей средой на чужой компьютер, ничего не устанавливая.

---

## Почему не «с нуля», а на minios-live

`minios-live` — не монолит, а конструктор:

```
linux-live/build.conf              # что собираем: дистрибутив, DE, вариант
linux-live/scripts/NN-модуль/      # шаги сборки
linux-live/environments/<de>/      # какие модули входят в окружение (симлинки)
```

Своя редакция = свои модули `10+`, а не форк 2200 файлов. Поэтому здесь нет
копии апстрима: скрипт клонирует его в `build/` и добавляет наше поверх.

```
minios-vibelinus/
├── build.conf                  # дельта: только отличия от стокового MiniOS
├── modules/
│   ├── 10-vibelive-base/       # идентичность, motd, fastfetch, каталоги
│   ├── 11-vibelive-dev/        # zsh/OMZ/starship, kitty, neovim, CLI-утилиты
│   ├── 12-vibelive-ai/         # CLI AI-агенты (npm + .deb из GitHub)
│   └── 13-vibelive-branding/   # обои, тема, меню, Welcome App
└── scripts/build-vibe-usb.sh   # клон апстрима + дельта + запуск стадий
```

---

## Сборка

```bash
make usb-check      # зависимости хоста (без root)
make usb            # сборка ISO: модули + образ
make usb-full       # с нуля: bootstrap → chroot → модули → ISO
make usb-modules    # только свои модули (быстрая итерация)
make usb-upstream   # обновить клон minios-live
make usb-config     # подготовить дерево сборки без запуска сборки
make usb-clean      # снести рабочий каталог
```

Результат: `build/vibelive-usb/work/iso/vibelinux-trixie-xfce-standard-amd64.iso`

### Требования к хосту

Debian/Ubuntu с:

```
debootstrap squashfs-tools xorriso mtools grub-common sbsigntool
rsync jq openssl curl binutils gpg gettext dosfstools xz-utils lz4 zstd
```

Плюс **`minios-dpkg-state` версии не ниже 12.2.0** из собственного
репозитория MiniOS — без него не работают стадии
`build-live`/`build-modules`/`build-boot` (апстрим `minios-live` 6.0.5
явно требует `>= 12.2.0`):

```bash
curl -fsSL https://deb.minios.dev/minios-linux.asc | sudo tee /etc/apt/keyrings/minios.asc >/dev/null
echo 'deb [signed-by=/etc/apt/keyrings/minios.asc] https://deb.minios.dev/debian generic main' \
  | sudo tee /etc/apt/sources.list.d/minios.list
sudo apt-get update && sudo apt-get install -y minios-dpkg-state
```

### Учётные данные live-сессии

В репозитории их нет. Хеши генерируются при сборке и живут только в
`build/vibelive-usb/build.conf` (chmod 600):

| Что | По умолчанию |
|---|---|
| Пользователь `vibe` | пароль `vibe` |
| Пароль root | случайный, пишется в `build/vibelive-usb/root-secret.txt` |

Переопределить:

```bash
VIBELIVE_USER_PASSWORD='...' VIBELIVE_ROOT_PASSWORD='...' make usb
```

Переменные читаются из окружения через `printenv` — в файлах репозитория
значений нет.

---

## Что внутри

### Базовый слой (`10-vibelive-base`)

- `/etc/os-release`, `/etc/vibelive-release`, `/etc/lsb-release` — система
  представляется как VibeLinux USB
- `motd` со шпаргалкой и `vibe-help`
- `fastfetch` с конфигом бренда
- `fonts-inter`, `fonts-jetbrains-mono`, диагностика железа

### Dev-стек (`11-vibelive-dev`)

| Что | Чем |
|---|---|
| Shell | zsh + Oh My Zsh (пиннинг коммита) + starship |
| Терминал | kitty (тот же `kitty.conf`, что в Arch-редакции) |
| Редакторы | neovim (базовый `init.lua` + подсказка про LazyVim), Zed (официальный tarball, best-effort) |
| CLI | eza, bat, fd, ripgrep, fzf, zoxide, btop |
| Git | git, git-lfs, lazygit, tig |
| Рантаймы | nodejs, npm, python3 + venv, pipx, build-essential |
| Мониторинг | diskwatch, netwatch (статические релизы, TUI) |

Конфиги лежат в `rootcopy-install/etc/skel` — попадают live-пользователю и
пользователю, созданному при установке на диск.

### AI-агенты (`12-vibelive-ai`)

Node-стек (npm):

| Команда | Пакет |
|---|---|
| `claude` | `@anthropic-ai/claude-code` |
| `qwen` | `@qwen-code/qwen-code` |
| `codex` | `@openai/codex` |
| `kimi` | `@moonshot-ai/kimi-code` |
| `kilo` | `@kilocode/cli` |
| `mimo` | `@mimo-ai/cli` |
| `opencode` | `opencode-ai` |
| `cline` | `cline` |
| `freebuff` | `freebuff` |

Готовые `.deb` из GitHub-релизов:

| Команда | Репозиторий |
|---|---|
| `crush` | `charmbracelet/crush` |
| `dmsh` | `dedomorozoff/dmsh` |
| `dmcode` | `dedomorozoff/dmcode` |
| `dmed` | `dedomorozoff/dmed` |

Статические бинарники из GitHub-релизов (tar.gz):

| Команда | Репозиторий |
|---|---|
| `diskwatch` | `matthart1983/diskwatch` (static linux tarball) |
| `netwatch` | `matthart1983/netwatch` (static linux tarball) |

`opencode` ставится из npm-пакета `opencode-ai@latest`. На декабрь 2026 это
ветка 1.19.x — публичного `opencode-ai` с мажорной версией 2 в npm нет.

Каждый агент ставится изолированно: сбой одного даёт предупреждение, но не
валит сборку. Что реально встало — `vibe-ai`.

**Чего здесь нет и почему:** Ollama, PyTorch, Open WebUI, ComfyUI. Корень
live-системы — слой в RAM; модели на несколько гигабайт не переживут
перезагрузку. Они ставятся после установки на диск (`sudo install-ollama`,
`sudo ai-setup`).

### Брендинг (`13-vibelive-branding`)

- обои `vibelinux-wallpaper.jpg` вместо стоковых MiniOS (все `monitorN`)
- заставка lightdm
- раздел «VibeLinux» в меню приложений (включая Zed, `vibe-ai`, DiskWatch, NetWatch)
- `vibe-welcome` — окно первых шагов (yad/zenity, с текстовым fallback)
- автозапуск приветствия — один раз на профиль
- гостевые драйверы VirtualBox (`virtualbox-guest-utils`, `virtualbox-guest-x11`)

---

## Чем это отличается от Arch-редакции

| | Arch (`make arch`) | USB (`make usb`) |
|---|---|---|
| Инициализация | systemd | systemd |
| Пакетный менеджер | pacman | apt |
| Обновления | rolling | по пересборке (`KERNEL_UPDATE_POLICY=track`) |
| Корень live | overlayfs | squashfs + `changes/` |
| Установщик | Calamares в ISO | отдельный проект `minios-installer` |

Скрипты `scripts/ai/*.sh` из Arch-линии здесь **не используются** напрямую:
они рассчитаны на pacman и на запись в установленную систему. AI-модуль
содержит собственные, deb-совместимые установщики.

---

## Изменение состава

Пакеты — `modules/NN-*/packages.list` (формат `condinapt`: `+pv=standard`,
`|| альтернатива`). Скрипты — `modules/NN-*/install`.

После правки:

```bash
make usb-modules    # пересборка только модулей, из кэша
```

Порядок модулей задаётся префиксом: `10`, `11`, `12`, `13`. Всё, что ≥10,
MiniOS считает дополнительными модулями и сохраняет исходную нумерацию.

---

## Обновление базы

```bash
make usb-upstream   # тянет master minios-live
```

Зафиксировать версию — через `VIBELIVE_REF`:

```bash
VIBELIVE_REF=v6.0.1 make usb
```

Текущий коммит апстрима пишется в `build/vibelive-usb/upstream-rev`.

---

## Известные ограничения

1. **Установка на диск** — отдельный подпроект MiniOS (`minios-installer`).
   В этом образе его нет; `make usb` собирает live-систему.
2. **Персистентность** включается в меню загрузчика. Раздел `changes/`
   создаётся вручную или установщиком.
3. **Обои** конвертируются из SVG на хосте сборки (ImageMagick/rsvg). Если
   конвертера нет — останутся стоковые обои MiniOS, сборка не упадёт.
4. **AI-агенты** зависят от внешних источников: имя npm-пакета или тег релиза
   может измениться. Модуль это переживает (warn, не fail), но `vibe-ai`
   покажет меньше строк.
5. **Русский язык меню загрузчика** требует `MENU_LANG=ru_RU` и наличия
   переводов в апстриме; при их отсутствии будет английский.

---

## Что проверено, а что нет

Проверено на этом хосте:

- `bash -n` по всем скриптам линии — синтаксис чист;
- клон апстрима (`v71ade0e`) и наложение дельты — 58 переопределений;
- генерация `build.conf` (361 строка, chmod 600), корректность SHA-512 хешей;
- копирование и симлинкование модулей в `environments/xfce`;
- все 66 имён пакетов из `packages.list` существуют в Debian trixie;
- имена npm-пакетов и теги GitHub-релизов AI-агентов — по факту запросов.

Не проверено:

- сквозная сборка ISO (`make usb`) — требует root и `minios-dpkg-state`;
- работа `install`-скриптов внутри chroot (debootstrap + apt);
- фактическая загрузка образа и старт XFCE;
- установка агентов из npm внутри chroot (сеть + node в chroot).

Первый прогон `make usb` стоит делать с `VERBOSITY_LEVEL=2` и смотреть
`build/vibelive-usb/logs/`.
