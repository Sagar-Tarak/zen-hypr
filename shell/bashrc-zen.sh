# zen-hypr shell setup (sourced from ~/.bashrc)
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
export EDITOR=nvim
export VISUAL=nvim
export TERMINAL=ghostty

if [[ $- == *i* ]]; then
  # Keep history from multiple terminals and retain more commands.
  shopt -s histappend checkwinsize
  if [[ ! -v HISTSIZE || ${HISTSIZE:-} == 500 ]]; then HISTSIZE=10000; fi
  if [[ ! -v HISTFILESIZE || ${HISTFILESIZE:-} == 500 ]]; then HISTFILESIZE=20000; fi
  : "${HISTCONTROL:=ignoreboth}"

  # Arch normally loads this globally. Provide a fallback for custom shells.
  if [[ ! -v 'BASH_COMPLETION_VERSINFO[0]' && -r /usr/share/bash-completion/bash_completion ]]; then
    source /usr/share/bash-completion/bash_completion
  fi

  # Respect an existing nvm setup when this snippet is added to an existing machine.
  if command -v mise >/dev/null 2>&1 && ! declare -F nvm >/dev/null &&
      [[ ! -s "${NVM_DIR:-$HOME/.nvm}/nvm.sh" ]]; then
    eval "$(mise activate bash)"
  fi
  command -v fzf >/dev/null 2>&1 && eval "$(fzf --bash)"
  command -v eza >/dev/null 2>&1 && alias ls='eza --icons=auto' ll='eza -lah --git --icons=auto'
  command -v bat >/dev/null 2>&1 && alias cat='bat -pp'
  alias v=nvim lg=lazygit ld=lazydocker pn=pnpm dc='docker compose'
  command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"
  command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"
fi
