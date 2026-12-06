# VibeCode OS — Полный список пакетов и программ

Этот документ содержит исчерпывающий список программного обеспечения, входящего в состав VibeCode OS.

---

## 📦 Редакции

### VibeCode OS Arch (основная)
Полноценная рабочая среда на **Arch Linux + KDE Plasma 6** — основной дистрибутив проекта.

**Размер ISO:** ~3-4 ГБ
**Размер после установки:** ~15-20 ГБ (с моделями и инструментами)

### VibeCode OS Full (Ubuntu, legacy)
Полноценная рабочая среда для разработки с GUI, AI-инструментами и полным dev-стеком.

**Размер ISO:** ~3-4 ГБ
**Размер после установки:** ~15-20 ГБ (с моделями и инструментами)

### VibeCode OS Minimal (Ubuntu, legacy)
Минимальная консольная система для серверов, контейнеров и развёртывания.

**Размер ISO:** ~600-800 МБ (оптимизировано)
**Размер после установки:** ~2-3 ГБ

### VibeLinux USB (Debian 13 + XFCE)
Портативная live-система для вайбкодинга прямо с флешки.
Собирается на базе `minios-live`, полный состав — в модулях
`minios-vibelinus/modules/*/packages.list`.

**Размер ISO:** ~1.6-2 ГБ
**Установка на диск:** через отдельный `minios-installer` (в образ не входит)

---
## 🐉 VibeCode OS Arch (основная)

### Базовая система

| Компонент | Версия / Описание |
|-----------|-------------------|
| **База** | Arch Linux (rolling) |
| **Окружение** | KDE Plasma 6 |
| **Дисплей-менеджер** | SDDM (autologin) |
| **Установщик** | Calamares |
| **Профиль сборки** | `archiso-vibelinux/` |

### Состав

- **Терминалы:** Kitty, Konsole; **оболочка:** Zsh + Oh My Zsh + Starship
- **CLI-утилиты:** eza, bat, fd, rg, fzf, zoxide, btop
- **Языки:** Python (pyenv), Node.js (nvm), Rust (rustup), Go, Java (SDKMAN!), PHP
- **Редакторы:** VS Code, Zed, Neovim (AstroNvim), Kate
- **AI-стек:** opencode, cline, qwen-code, claude-code, codex, kilo, mimo, continue, crush, kimi, freebuff, sourcecraft, koda (предустановлены), dmsh, dmcode, dmed, Ollama (post-install), Python AI-библиотеки (post-install)
- **Инструменты:** Git, lazygit, Docker + docker-compose
- **Графика:** Pinta, Spectacle, Flameshot; **БД:** sqlite3 + sqliteman
- **Браузер:** Firefox; **AUR:** yay, zed-editor-bin, visual-studio-code-bin, calamares

Подробный состав: [BUILD-INSTRUCTIONS.md](BUILD-INSTRUCTIONS.md)

---

## 🖥️ VibeCode OS Full (Ubuntu, legacy)

### Базовая система

| Компонент | Версия / Описание |
|-----------|-------------------|
| **База** | Ubuntu 24.04 LTS (Noble Numbat) |
| **Ядро** | linux-image-generic (6.8+) |
| **Окружение** | KDE Plasma |
| **Дисплей-менеджер** | SDDM |
| **Установщик** | Ubiquity |

### Терминал и оболочка

| Программа | Назначение |
|-----------|------------|
| **Kitty** | GPU-ускоренный терминал по умолчанию |
| **Zsh** | Оболочка по умолчанию |
| **Oh My Zsh** | Фреймворк для настройки Zsh |
| **Starship** | Кроссплатформенный промпт |
| **eza** | Современная замена `ls` с иконками |
| **bat** | Замена `cat` с подсветкой синтаксиса |
| **fd** | Быстрая замена `find` |
| **ripgrep (rg)** | Быстрый поиск текста |
| **fzf** | Нечёткий поиск (fuzzy finder) |
| **zoxide** | Умные переходы по каталогам (`z` вместо `cd`) |
| **btop** | Стильный монитор ресурсов |

### Языки программирования

| Язык | Менеджер | Версии |
|------|----------|--------|
| **Python** | pyenv | 3.11.11, 3.12.8 (по умолчанию) |
| **Node.js** | nvm | LTS + latest |
| **Rust** | rustup | Стабильный toolchain |
| **Go** | Прямая установка | Свежая версия (1.26+) |
| **Java** | SDKMAN! | Java 21 LTS (Temurin) |
| **PHP** | Системный пакет | PHP 8.3+ с расширениями |

### Редакторы и IDE

| Редактор | Описание |
|----------|----------|
| **VSCodium** | Open Source аналог VS Code с расширениями |
| **VS Code** | Проприетарный редактор Microsoft (полная совместимость) |
| **Neovim** + AstroNvim | Готовая конфигурация с LSP |
| **Zed** | Быстрый современный редактор |

#### Расширения VSCodium

**Инструменты разработки:**
- GitLens — расширенные возможности Git
- Docker — управление контейнерами
- Python + Pylance — поддержка Python
- ESLint + Prettier — линтинг и форматирование
- Rust Analyzer — поддержка Rust
- Go — поддержка Go
- C/C++ — поддержка C/C++
- Java Extension Pack — поддержка Java
- YAML + JSON + XML + TOML — поддержка форматов
- GitHub Actions — интеграция с GitHub
- REST Client / Thunder Client — тестирование API

**Темы и иконки:**
- Material Icon Theme
- Tokyo Night (тема по умолчанию)
- Catppuccin

**AI-инструменты:**
- Kilo Code — AI-ассистент (локальные модели)
- Continue — локальные AI-модели
- Aider AI Chat — AI-парное программирование
- GitHub Copilot + Copilot Chat
- Ollama AI — интеграция с локальным Ollama

**Утилиты:**
- Code Spell Checker
- Better Comments
- Markdown All in One

### Инструменты разработки

| Инструмент | Назначение |
|------------|------------|
| **Git** | Контроль версий |
| **lazygit** | TUI-клиент для Git |
| **Docker** | Контейнеризация |
| **Docker Compose** | Оркестрация контейнеров |

### AI-стек

| Компонент | Описание |
|-----------|----------|
| **Ollama** | Запуск локальных LLM |
| **Open WebUI** | Веб-интерфейс для Ollama (порт 3000) |
| **ai-chat** | Терминальный AI-чат (Ollama) |
| **opencode** | Open-source AI coding agent (TUI) |
| **qwen-code** | Qwen AI coding agent (npm global) |
| **sourcecraft** | SourceCraft Code Assistant CLI (Яндекс, npm/install.sh) |
| **koda** | Koda CLI — AI coding assistant (ООО «Кода», форк gemini-cli, npm) |
| **freebuff** | Freebuff — бесплатный AI coding agent (npm global, Codebuff) |
| **dmsh** | Natural Language Shell (offline AI assistant) |
| **qoder** | Qoder CLI — автономный AI-агент для кодинга (https://qoder.com/cli) |
| **pi** | Pi CLI — coding agent с инструментами read/bash/edit/write (https://pi.dev) + расширение pi-freeflow (провайдер моделей OMP/Pi) |
| **dmcode** | Терминальный AI coding agent (GitHub-релиз) |
| **dmed** | Терминальный AI-редактор (GitHub-релиз) |

#### Модели Ollama (по умолчанию)

| Модель | Описание | Размер |
|--------|----------|--------|
| **llama3.2** | Универсальная модель | ~2 ГБ |
| **codellama** | Для программирования | ~4 ГБ |
| **qwen2.5-coder** | Современная кодинг-модель | ~4 ГБ |

#### Python AI-библиотеки

Системное виртуальное окружение `/opt/vibecode/ai-venv` (запуск: `python-ai`):

- PyTorch (CPU-версия)
- Transformers, Accelerate
- LangChain Core
- LlamaIndex
- ChromaDB (векторная БД)
- HuggingFace Hub (huggingface-cli)
- Ollama Python SDK
- Aider

#### Генерация изображений

| Компонент | Описание |
|-----------|----------|
| **ComfyUI** | Node-based интерфейс для Stable Diffusion |
| **Stable Diffusion 1.5** | Базовая модель (опционально) |

**Запуск:** `sudo bash scripts/ai/start-sd.sh` → http://localhost:8188

### Шрифты

| Шрифт | Описание |
|-------|----------|
| **JetBrains Mono** | Моноширинный шрифт с лигатурами |
| **Fira Code** | Моноширинный шрифт с лигатурами |
| **Cascadia Code** | Моноширинный шрифт от Microsoft |
| **Hack** | Классический моноширинный шрифт |
| **DejaVu** | Системные шрифты |

### Графические приложения

| Приложение | Назначение |
|------------|------------|
| **Pinta** | Лёгкий графический редактор (аналог Paint.NET) |

### Работа с базами данных

| Инструмент | Назначение |
|------------|------------|
| **sqlite3** | CLI-клиент для SQLite |
| **DB Browser for SQLite** | Лёгкий GUI для просмотра и редактирования SQLite-баз |

### Системные утилиты

| Утилита | Назначение |
|---------|------------|
| btop | Монитор процессов |
| neofetch | Информация о системе |
| curl | Загрузка файлов |
| wget | Загрузка файлов |
| unzip / zip | Архиваторы |
| p7zip-full | Поддержка 7z |
| build-essential | Компиляторы GCC, make |
| ca-certificates | SSL-сертификаты |
| software-properties-common | Управление репозиториями |
| network-manager | Управление сетью |
| virtualbox-guest-utils | Поддержка VirtualBox |
| virtualbox-guest-desktop | Интеграция VirtualBox в GUI |
| firefox | Веб-браузер |
| nano | Текстовый редактор |
| vim | Текстовый редактор |
| net-tools | Сетевые утилиты |
| iputils-ping | Утилита ping |
| traceroute | Трассировка маршрутов |
| tree | Визуализация дерева файлов |
| mc | Файловый менеджер |
| tmux | Терминальный мультиплексор |

### Брендинг

| Компонент | Описание |
|-----------|----------|
| **Темы KDE (KVantum) / GTK** | Фирменная тема VibeCode OS |
| **Иконки** | Кастомные иконки |
| **Обои** | Подборка обоев в стиле VibeCode |
| **Plymouth** | Анимация загрузки |
| **GRUB theme** | Тема загрузчика |

---

## 🖥️ VibeCode OS Minimal (Ubuntu, legacy)

### Базовая система

| Компонент | Версия / Описание |
|-----------|-------------------|
| **База** | Ubuntu 24.04 LTS (Noble Numbat) |
| **Ядро** | linux-image-generic, linux-headers-generic (опционально) |
| **Live-поддержка** | casper, squashfs-tools |
| **Initramfs** | initramfs-tools |

### Консольные утилиты (базовый набор)

| Утилита | Назначение |
|---------|------------|
| **Zsh** | Оболочка по умолчанию |
| **Tmux** | Терминальный мультиплексор |
| **Nano** | Текстовый редактор |
| **Vim-tiny** | Текстовый редактор |
| **btop** | Монитор процессов |
| **curl** | Загрузка файлов (HTTP/HTTPS) |
| **wget** | Загрузка файлов |
| **unzip** | Распаковка ZIP |
| **git** | Контроль версий (опционально) |
| **build-essential** | Компиляторы GCC, make (опционально) |
| **ca-certificates** | SSL-сертификаты |
| **NetworkManager** | Управление сетью |
| **iputils-ping** | Утилита ping |
| **virtualbox-guest-utils** | Поддержка VirtualBox |
| **sudo** | Выполнение от root |

### Опциональные пакеты

Могут быть добавлены раскомментированием в `scripts/legacy/base/minimal-packages.sh`:

| Пакет | Назначение | Размер |
|-------|------------|--------|
| **linux-headers-generic** | Заголовки ядра для модулей | +~100 МБ |
| **mc** | Midnight Commander | +~5 МБ |
| **tree** | Визуализация дерева файлов | +~50 КБ |
| **traceroute** | Трассировка маршрутов | +~100 КБ |
| **net-tools** | ifconfig, netstat | +~200 КБ |
| **zip, p7zip-full** | Дополнительные архиваторы | +~2 МБ |
| **software-properties-common** | add-apt-repository | +~2 МБ |
| **neofetch** | Информация о системе | +~500 КБ |

**Подробнее:** `docs/MINIMAL-PACKAGES.md`

---

## 📋 Сравнение редакций

| Пакет / Программа | Full (Ubuntu, legacy) | Minimal (базовый) | Minimal (опционально) |
|-------------------|----------------------|-------------------|----------------------|
| KDE Plasma | ✅ | ❌ | ❌ |
| Kitty | ✅ | ❌ | ❌ |
| Zsh | ✅ | ✅ | ✅ |
| Oh My Zsh | ✅ | ❌ | ❌ |
| Starship | ✅ | ❌ | ❌ |
| CLI-утилиты (eza, bat, fd, rg, fzf) | ✅ | ❌ | ❌ |
| Python + pyenv | ✅ | ❌ | ❌ |
| Node.js + nvm | ✅ | ❌ | ❌ |
| Rust + rustup | ✅ | ❌ | ❌ |
| Go | ✅ | ❌ | ❌ |
| Java + SDKMAN! | ✅ | ❌ | ❌ |
| PHP | ✅ | ❌ | ❌ |
| VSCodium | ✅ | ❌ | ❌ |
| VS Code | ✅ | ❌ | ❌ |
| Neovim | ✅ | ❌ | ❌ |
| Zed | ✅ | ❌ | ❌ |
| Git | ✅ | ❌ | ✅ |
| Docker | ✅ | ❌ | ❌ |
| Ollama | ✅ | ❌ | ❌ |
| Open WebUI | ✅ | ❌ | ❌ |
| ai-chat | ✅ | ❌ | ❌ |
| Aider | ✅ | ❌ | ❌ |
| ComfyUI | ✅ | ❌ | ❌ |
| Pinta | ✅ | ❌ | ❌ |
| SQLite3 + DB Browser | ✅ | ❌ | ❌ |
| Python AI-библиотеки | ✅ | ❌ | ❌ |
| Шрифты (JetBrains Mono, Fira Code) | ✅ | ❌ | ❌ |
| Tmux | ✅ | ✅ | ✅ |
| Nano | ✅ | ✅ | ✅ |
| Vim-tiny | ✅ | ✅ | ✅ |
| btop | ✅ | ✅ | ✅ |
| MC | ✅ | ❌ | ✅ |
| tree | ✅ | ❌ | ✅ |
| build-essential | ✅ | ❌ | ✅ |
| linux-headers | ✅ | ❌ | ✅ |

---

## 🖥️ VibeLinux Arch

Отдельная редакция на базе Arch Linux с KDE Plasma.

### Базовая система

| Компонент | Описание |
|-----------|----------|
| **База** | Arch Linux (rolling release) |
| **Ядро** | linux (latest) |
| **Окружение** | KDE Plasma Desktop |
| **Дисплей-менеджер** | SDDM |
| **Установщик** | Calamares (графический) |

### Включённое ПО

| Категория | Пакеты |
|-----------|--------|
| **Терминал и оболочка** | Kitty, Zsh, Oh My Zsh, Starship, eza, bat, fd, ripgrep, fzf, zoxide, btop |
| **Языки** | Python, Node.js/npm/nvm, Rust/rustup, Go, Java (SDKMAN!), PHP, pyenv |
| **Редакторы** | VS Code, Zed, Neovim + AstroNvim, Kate |
| **AI-стек** | opencode, cline, qwen-code, claude-code, codex, kilo, mimo, continue, crush, kimi, freebuff, sourcecraft, koda, dmsh, dmcode, dmed — **все CLI-агенты предустановлены в ISO**; Ollama — post-install (`install-ollama`); Python AI-библиотеки post-install (`setup-ai-stack.sh`) |
| **Графические приложения** | Pinta, Spectacle, Ark, Flameshot |
| **Базы данных** | sqlite3, sqliteman (GUI) |
| **Контейнеры** | Docker, docker-compose |
| **Браузер** | Firefox |
| **Шрифты** | JetBrains Mono (вкл. Nerd Font), Fira Code, Cascadia Code, Hack, DejaVu, Noto |
| **Утилиты** | fastfetch, mc, p7zip, lazygit, jq, git, flatpak, VirtualBox Guest |

### Установка

1. Загрузиться с ISO (BIOS или UEFI)
2. На рабочем столе — ярлык **Install VibeLinux** (Calamares)
3. Пройти шаги: язык → раскладка → разметка диска → пользователь → установка
4. Перезагрузиться

**Сборка ISO:** `make arch` или `sudo bash scripts/build/build-vibe-arch.sh`

---

## 🔧 Требования к ресурсам

### Full версия

**Минимум:**
- RAM: 8 ГБ
- Диск: 25 ГБ
- CPU: 4 ядра

**Рекомендуется:**
- RAM: 16-32 ГБ
- Диск: 50+ ГБ (SSD)
- CPU: 6+ ядер
- GPU: NVIDIA с 8+ ГБ VRAM (для AI)

### Minimal версия

**Минимум:**
- RAM: 1 ГБ
- Диск: 5 ГБ
- CPU: 2 ядра

**Рекомендуется:**
- RAM: 2-4 ГБ
- Диск: 10+ ГБ
- CPU: 4 ядра

---

## 📝 Примечания

1. **AI-модели** загружаются отдельно после установки через `scripts/ai/install-ollama-models.sh`
2. **Проприетарные драйверы NVIDIA** устанавливаются через `scripts/drivers/install-nvidia.sh`
3. **Расширения VSCodium** устанавливаются автоматически при первом запуске
4. **Python AI-библиотеки** предустановлены в `/opt/vibecode/ai-venv`, запуск: `python-ai`
5. **ComfyUI** требует дополнительной загрузки моделей Stable Diffusion
6. **Minimal → Full:** Используйте мастер доустановки `sudo make legacy-upgrade` для доустановки компонентов
