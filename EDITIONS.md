# VibeCode OS — Три редакции

Этот документ описывает различия между редакциями VibeCode OS.

**Основная линия — Arch Linux (rolling): полная (KDE Plasma 6) и минимальная (CLI) редакции.**
Портативная редакция — Debian 13 + XFCE (VibeLinux USB).
Ubuntu-редакции (Full / Lite) поддерживаются в статусе legacy.

---

## 📦 Редакции

### VibeCode OS Arch (основная)
**Полноценная рабочая среда на Arch Linux + KDE Plasma 6**

```
┌─────────────────────────────────────────────┐
│  VibeCode OS Arch                           │
│  ────────────────────                       │
│  • Графический установщик (Calamares)       │
│  • KDE Plasma 6 + SDDM (autologin)          │
│  • Полный Dev-стек из коробки               │
│  • AI-инструменты (Ollama, opencode, qwen)  │
│  • VS Code, Zed, Neovim, Kate                │
│  • Python, Node.js, Rust, Go, Java, PHP     │
│  • Docker, lazygit                          │
│  • Брендинг VibeLinux                       │
│                                              │
│  Размер ISO: ~3-4 ГБ                        │
│  Размер после установки: ~15-20 ГБ          │
└─────────────────────────────────────────────┘
```

**Для кого:**
- Разработчики всех уровней
- AI-энтузиасты и исследователи
- Любители кастомизации и keyboard-driven интерфейсов

**Состав:**
- KDE Plasma 6 + SDDM (дисплей-менеджер, autologin)
- Установщик: Calamares (ярлык на рабочем столе)
- Терминалы: Kitty, Konsole; Zsh + Oh My Zsh + Starship
- CLI-утилиты (eza, bat, fd, rg, fzf, zoxide, btop)
- Языки: Python (pyenv), Node.js (nvm), Rust (rustup), Go, Java (SDKMAN!), PHP
- Редакторы: VS Code, Zed, Neovim (AstroNvim), Kate
- AI-стек: opencode, cline, qwen-code, claude-code, codex, kilo, mimo, continue, crush, kimi, freebuff (предустановлены), dmsh, dmcode, dmed, Ollama (post-install), Python AI-библиотеки (post-install)
- Инструменты: Git, lazygit, Docker + docker-compose
- Графика: Pinta, Spectacle, Flameshot; БД: sqlite3 + sqliteman
- Браузер: Firefox; AUR-пакеты: yay, zed-editor-bin, visual-studio-code-bin, calamares
- Брендинг: темы, обои, иконки, Plymouth, KDE-тема

**Сборка:**

```bash
make arch
```

**Скрипт:** `scripts/build/build-vibe-arch.sh`
**Профиль:** `archiso-vibelinux/`

---

### VibeCode OS Minimal (Arch Linux)
**Минимальная консольная система на Arch Linux**

```
┌─────────────────────────────────────────────┐
│  VibeCode OS Minimal                        │
│  ─────────────────────────                  │
│  • Текстовый установщик (archinstall)       │
│  • Только CLI (без GUI)                     │
│  • Базовые утилиты (btop, mc, git, zsh)     │
│  • Arch Linux (rolling release)             │
│  • Скрипт доустановки vibecode-upgrade      │
│                                              │
│  Размер ISO: ~400-600 МБ                    │
│  Размер после установки: ~1-2 ГБ            │
└─────────────────────────────────────────────┘
```

**Для кого:**
- Серверные развёртывания
- Контейнеризация (Docker-хосты)
- Опытные пользователи, желающие настроить систему с нуля
- Виртуальные машины с ограниченными ресурсами

**Состав:**
- Arch Linux (rolling release)
- Ядро: linux, linux-firmware
- Консольные утилиты: btop, mc, nano, vim, tmux, fish
- Консоль по-человечески: кириллица (UTF-8 + Unicode-шрифт Terminus, размер подбирается под разрешение), раскладка RU/EN по **Alt+Shift**, мышь в TTY (gpm: выделение, вставка, клики в mc)
- Сеть: curl, wget, git, NetworkManager, openssh
- Архиваторы: unzip, zip, p7zip, zstd
- Установщик: archinstall (TUI) + обёртка `vinstall`
- AI-агенты из коробки: `claude`, `codex`, `qwen`, `kimi`, `kilo`, `mimo`, `cn`, `koda`, `src`, `dmed`, `dmsh`, `dmcode`, `crush`, `opencode`, `agy`, `freebuff`
- **Доустановка AI-стека:** `/opt/vibecode/scripts/ai/setup-ai-stack.sh`

---

### VibeLinux USB (Debian 13 + XFCE)
**Портативная live-система для вайбкодинга прямо с флешки**

```
┌─────────────────────────────────────────────┐
│  VibeLinux USB                              │
│  ──────────────────                         │
│  • Live-система без установки                │
│  • Debian 13 trixie + XFCE                  │
│  • Персистентность через раздел changes/    │
│  • zsh, starship, kitty, neovim             │
│  • AI-агенты CLI (npm + .deb)                │
│  • Брендинг VibeLinux + Welcome App         │
│                                              │
│  Размер ISO: ~1.6-2 ГБ                      │
│  База сборки: minios-live                   │
└─────────────────────────────────────────────┘
```

**Для кого:**
- Разработчики, работающие на чужих машинах
- Демо и воркшопы без установки системы
- Ремонт/диагностика: загрузился — и уже есть git, rg, neovim
- Флешка «своя среда всегда с собой»

**Состав:**
- Debian 13 trixie + XFCE
- Shell: zsh + Oh My Zsh + starship; терминал kitty
- CLI: eza, bat, fd, ripgrep, fzf, zoxide, btop, fastfetch
- Git: git, git-lfs, lazygit, tig
- Редактор: Neovim (базовый конфиг + подсказка про LazyVim)
- AI-агенты: claude, qwen, codex, kimi, kilo, mimo, opencode, crush, dmsh, dmcode, dmed
- Брендинг: обои, заставка lightdm, раздел меню, `vibe-welcome`
- Ollama и тяжёлый AI-стек — **post-install** (корень live — слой в RAM)

**Сборка:**

```bash
make usb            # сборка ISO
make usb-check      # зависимости хоста
make usb-modules    # только свои модули
```

**Скрипт:** `minios-vibelinus/scripts/build-vibe-usb.sh`
**Дельта конфигурации:** `minios-vibelinus/build.conf`
**Документация:** [docs/VIBELINUX-USB.md](docs/VIBELINUX-USB.md)

---

### VibeCode OS Full (Ubuntu, legacy)
**Полноценная рабочая среда для разработки**

```
┌─────────────────────────────────────────────┐
│  VibeCode OS Full                           │
│  ──────────────────                         │
│  • Графический установщик (Ubiquity)        │
│  • KDE Plasma Desktop Environment           │
│  • Полный Dev-стек из коробки               │
│  • AI-инструменты (Ollama, Open WebUI)      │
│  • VSCodium, VS Code, Neovim, Zed            │
│  • Python, Node.js, Rust, Go, Java          │
│  • Docker, lazygit                          │
│  • Брендинг VibeCode OS                     │
│                                              │
│  Размер ISO: ~3-4 ГБ                        │
│  Размер после установки: ~15-20 ГБ          │
└─────────────────────────────────────────────┘
```

**Для кого:**
- Разработчики всех уровней
- AI-энтузиасты и исследователи
- Студенты и начинающие разработчики
- Любители keyboard-driven интерфейсов

**Состав:**
- Всё из Minimal +
- KDE Plasma Desktop Environment
- SDDM (дисплей-менеджер)
- Kitty (GPU-ускоренный терминал)
- Zsh + Oh My Zsh + Starship
- CLI-утилиты (eza, bat, fd, rg, fzf, zoxide, btop)
- Языки: Python, Node.js, Rust, Go, Java
- Редакторы: VSCodium, VS Code, Neovim (AstroNvim), Zed
- Инструменты: Git, lazygit, Docker
- AI-стек: Ollama, Open WebUI, ai-chat, Aider, ComfyUI
- Python AI-библиотеки (PyTorch, Transformers, LangChain)
- Шрифты: JetBrains Mono, Fira Code, Cascadia Code
- Брендинг: темы, обои, иконки, Plymouth, KDE-тема

---

## 🔄 Доустановка (Minimal → Full)

Если вы установили **Minimal** версию, вы можете доустановить компоненты до **Full**:

```bash
# Запуск мастера доустановки
sudo vibecode-upgrade
```

### Категории для установки

| № | Категория | Размер | Что включает |
|---|-----------|--------|--------------|
| 1 | Терминал и оболочка | ~200 МБ | Kitty, Zsh, Oh My Zsh, Starship, CLI-утилиты |
| 2 | Языки программирования | ~1-2 ГБ | Python, Node.js, Rust, Go, Java |
| 3 | Редакторы и IDE | ~800 МБ - 1.5 ГБ | VSCodium, VS Code, Neovim, Zed |
| 4 | Инструменты разработчика | ~500 МБ | Git, lazygit, Docker |
| 5 | AI-стек | ~10-20 ГБ | Ollama, Open WebUI, ai-chat, Aider, ComfyUI, Python AI |
| 6 | Драйверы NVIDIA | ~1 ГБ | Проприетарные драйверы |

### Быстрая доустановка

Установить всё сразу (аналог Full версии):

```bash
sudo vibecode-upgrade
# Выбрать: A (установить всё)
```

---

## 📊 Сравнение редакций

| Компонент | Minimal | Full |
|-----------|---------|------|
| **GUI (KDE Plasma)** | ❌ | ✅ |
| **Kitty терминал** | ❌ | ✅ |
| **Zsh + Oh My Zsh** | ✅ | ✅ |
| **Starship** | ❌ | ✅ |
| **CLI-утилиты (eza, bat, fd, rg...)** | ❌ | ✅ |
| **Python + pyenv** | ❌ | ✅ |
| **Node.js + nvm** | ❌ | ✅ |
| **Rust + rustup** | ❌ | ✅ |
| **Go** | ✅ | ✅ |
| **Java + SDKMAN!** | ❌ | ✅ |
| **VSCodium** | ❌ | ✅ |
| **VS Code** | ❌ | ✅ |
| **Neovim** | ✅ (базовый) | ✅ (AstroNvim) |
| **Zed** | ❌ | ✅ |
| **Git** | ✅ | ✅ |
| **lazygit** | ❌ | ✅ |
| **Docker** | ❌ | ✅ |
| **Ollama** | ❌ | ✅ |
| **Open WebUI** | ❌ | ✅ |
| **ai-chat** | ❌ | ✅ |
| **Aider** | ❌ | ✅ |
| **ComfyUI** | ❌ | ✅ |
| **Python AI-библиотеки** | ❌ | ✅ |
| **Шрифты (JetBrains Mono...)** | ❌ | ✅ |
| **MC (Midnight Commander)** | ✅ | ✅ |
| **Tmux** | ✅ | ✅ |
| **Скрипт vibecode-upgrade** | ✅ | ❌ (не нужен) |

---

## 🚀 Сценарии использования

### Сценарий 1: Сервер
**Выбор:** Minimal
**Почему:** Минимальный размер, нет лишних компонентов, только базовые утилиты

### Сценарий 2: Разработка с нуля
**Выбор:** Minimal → Full (через vibecode-upgrade)
**Почему:** Контроль над устанавливаемыми компонентами

### Сценарий 3: Рабочая станция
**Выбор:** Full
**Почему:** Готовая среда разработки с KDE Plasma из коробки

### Сценарий 4: Виртуальная машина
**Выбор:** Minimal
**Почему:** Меньше требований к ресурсам

### Сценарий 5: AI-разработка
**Выбор:** Full
**Почему:** Все AI-инструменты предустановлены

---

## 📥 Сборка

### Minimal ISO

```bash
# Сборка
make arch-mini

# Быстрая пересборка (с сохранением chroot)
make arch-mini-keep
```

**Скрипт:** `scripts/build/build-vibe-arch-minimal.sh`
**Профиль:** `archiso-vibelinux-minimal/`

### Full ISO

```bash
# Сборка
make arch
```

**Скрипт:** `scripts/build/build-vibe-arch.sh`
**Профиль:** `archiso-vibelinux/`

### VibeLinux USB ISO

```bash
# Проверка зависимостей хоста (без root)
make usb-check

# Сборка
make usb

# Только модули (быстрая итерация)
make usb-modules

# Полная сборка с нуля (bootstrap → ISO)
make usb-full
```

**Скрипт:** `minios-vibelinus/scripts/build-vibe-usb.sh`
**Дельта конфигурации:** `minios-vibelinus/build.conf`
**База:** клон `minios-live` в `build/vibelive-usb/upstream`

---

## 📚 Документация

- [PACKAGES.md](PACKAGES.md) — полный список пакетов
- [VIBELINUX-USB.md](docs/VIBELINUX-USB.md) — портативная редакция (Debian + XFCE)
- [MINIMAL-UPGRADE.md](docs/MINIMAL-UPGRADE.md) — мастер доустановки (из системы)
- [UPGRADE-MINIMAL.md](docs/UPGRADE-MINIMAL.md) — мастер доустановки (из репозитория)
- [DEVSTACK.md](docs/DEVSTACK.md) — dev-стек
- [AI-STACK.md](docs/AI-STACK.md) — AI-стек
