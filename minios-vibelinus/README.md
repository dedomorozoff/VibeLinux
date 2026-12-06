# minios-vibelinus

Исходники редакции **VibeLinux USB** — live-образ на базе
[`minios-live`](https://github.com/minios-linux/minios-live)
(Debian 13 trixie + XFCE).

Полное описание: [`docs/VIBELINUX-USB.md`](../docs/VIBELINUX-USB.md).

---

## Быстрый старт

```bash
make usb-check      # зависимости хоста
make usb            # сборка ISO
```

Результат: `build/vibelive-usb/work/iso/*.iso`

---

## Структура

```
build.conf                    # дельта поверх апстримного linux-live/build.conf
modules/
  10-vibelive-base/           # идентичность, motd, fastfetch
  11-vibelive-dev/            # zsh/OMZ/starship, kitty, neovim, CLI
  12-vibelive-ai/             # CLI AI-агенты
  13-vibelive-branding/       # обои, меню, Welcome App
scripts/
  build-vibe-usb.sh           # сборка: клон + дельта + модули + стадии
```

## Ключевые решения

**Дельта, а не полный конфиг.** `build.conf` здесь содержит только отличия от
MiniOS. Скрипт сборки берёт апстримный файл и накладывает дельту — так
обновление апстрима не требует ручного мержа. Исключение: значения, которые
обязаны быть нашими (`DISTRIBUTION`, `DESKTOP_ENVIRONMENT`, `LIVEKITNAME`).

**Модули, а не форк.** Своя редакция = свои модули `10+`. Апстрим не
копируется в репозиторий: он клонируется в `build/vibelive-usb/upstream`.
Отслеживаемый коммит — `build/vibelive-usb/upstream-rev`.

**Учётные данные не коммитятся.** Хеши паролей live-сессии генерируются при
сборке в `build/vibelive-usb/build.conf` (chmod 600). Значения берутся из
окружения (`VIBELIVE_USER_PASSWORD`, `VIBELIVE_ROOT_PASSWORD`), пароль root по
умолчанию случайный — см. `build/vibelive-usb/root-secret.txt`.

**Изоляция сбоев агентов.** Каждый AI-агент ставится отдельно; сбой даёт
`warning`, но не валит сборку. Реестр установленного — `vibe-ai` в образе.

## Порядок модулей

| Префикс | Что означает |
|---|---|
| `01`–`09` | базовые модули MiniOS (ядро, прошивки, GUI, DE, приложения) |
| `10`+ | дополнительные модули; нумерация сохраняется как есть |

Наши модули идут после апстримных, поэтому `13-vibelive-branding` может
переопределять обои и тему, выставленные в `04-xfce-desktop`.

## Отладка

```bash
# оставить дерево сборки и посмотреть, что попало в chroot
make usb-config

# пересобрать только модули, без bootstrap
make usb-modules

# полный лог
ls build/vibelive-usb/logs/
```

Внутри chroot модулю доступны `/minioslib`, `/minios_build.conf` (файл с
переменными сборки, создаётся в `/`), `/condinapt`, `/condinapt.map` и
`/packages.list`. Пути `SCRIPT_DIR/minios_build.conf` **не работают** — этих
файлов в каталоге модуля нет.
