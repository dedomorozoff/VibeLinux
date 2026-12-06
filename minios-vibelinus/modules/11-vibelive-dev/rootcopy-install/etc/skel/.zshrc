# VibeLinux USB — Zsh
#
# Кладётся в /etc/skel/.zshrc, поэтому подхватывается live-пользователем
# и пользователем, созданным при установке на диск.

# ── Oh My Zsh ────────────────────────────────────────────────────────────────
export ZSH="/usr/share/oh-my-zsh"
ZSH_THEME="robbyrussell"          # визуал даёт starship, тема OMZ минимальна
DISABLE_AUTO_UPDATE="true"        # live-система: обновления не нужны
DISABLE_UNTRACKED_FILES_DIRTY="true"
HIST_STAMPS="yyyy-mm-dd"

plugins=(
  git
  sudo
  extract
  z
  zsh-autosuggestions
  zsh-syntax-highlighting
)

if [[ -r "${ZSH}/oh-my-zsh.sh" ]]; then
  source "${ZSH}/oh-my-zsh.sh"
fi

# Плагины Debian-пакетов (если OMZ не поставился — не падаем)
for p in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
         /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  [[ -r "$p" ]] && source "$p"
done

# ── Окружение ────────────────────────────────────────────────────────────────
export EDITOR="nvim"
export VISUAL="nvim"

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"

# npm-глобальные пакеты и pipx — без sudo
export PATH="$HOME/.local/bin:$HOME/.local/share/pipx/bin:$PATH"
export NPM_CONFIG_PREFIX="$HOME/.local/share/npm"

# ── История ──────────────────────────────────────────────────────────────────
HISTSIZE=100000
SAVEHIST=100000
HISTFILE="$HOME/.zsh_history"
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS

# ── Aliases ──────────────────────────────────────────────────────────────────
alias ll='eza -la --git --group-directories-first'
alias l='eza -lbah --git --group-directories-first'
alias lt='eza --tree --level=2'
alias cat='bat --paging=never'
alias fd='fd --hidden --exclude .git'
alias g='git'
alias lg='lazygit'
alias v='nvim'
alias ff='fastfetch'
alias ai='vibe-ai'

# ── Starship ─────────────────────────────────────────────────────────────────
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

# ── Приветствие в интерактивной сессии ───────────────────────────────────────
if [[ -o interactive ]]; then
  if [[ ! -f "${XDG_CACHE_HOME}/vibelive-greeted" ]]; then
    mkdir -p "${XDG_CACHE_HOME}"
    : > "${XDG_CACHE_HOME}/vibelive-greeted"
    command -v fastfetch >/dev/null 2>&1 && fastfetch --config /etc/fastfetch/config.jsonc 2>/dev/null
  fi
fi
