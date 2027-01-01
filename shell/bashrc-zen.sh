# zen-hypr shell setup (sourced from ~/.bashrc)
export PATH="$HOME/.local/bin:$PATH"
export EDITOR=nvim
export VISUAL=nvim
export TERMINAL=ghostty

if [[ $- == *i* ]]; then
  command -v fzf >/dev/null 2>&1 && eval "$(fzf --bash)"
  command -v eza >/dev/null 2>&1 && alias ls='eza --icons=auto' ll='eza -lah --git --icons=auto'
  command -v bat >/dev/null 2>&1 && alias cat='bat -pp'
  alias v=nvim lg=lazygit ld=lazydocker pn=pnpm dc='docker compose'
  command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"
  command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"
fi
