#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
WITH_PACKAGES=0
WITH_DEV=0
WITH_DUNST=0
BACKUP_SUFFIX=".bak.$(date +%Y%m%d-%H%M%S-%N)"

for arg in "$@"; do
  case "$arg" in
    --packages) WITH_PACKAGES=1 ;;
    --dev) WITH_DEV=1 ;;
    --with-dunst) WITH_DUNST=1 ;;
    --all) WITH_PACKAGES=1; WITH_DEV=1; WITH_DUNST=1 ;;
    -h|--help)
      echo "Usage: ./install.sh [--packages] [--dev] [--with-dunst] [--all]"
      echo "  --packages    Install desktop packages and enable EarlyOOM and Bluetooth"
      echo "  --dev         Install dev/CLI tools (dev-packages.txt), enable Docker, link dev configs"
      echo "  --with-dunst  Also symlink dunst/dunstrc (for fresh Arch installs)"
      echo "  --all         Same as --packages --dev --with-dunst"
      exit 0
      ;;
    *) printf 'Unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

link_item() {
  local src="$1" dst="$2" backup=""
  if [ ! -e "$src" ]; then
    printf 'Config source is missing: %s\n' "$src" >&2
    return 1
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink -- "$dst")" = "$src" ]; then
    return 0
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    backup="${dst}${BACKUP_SUFFIX}"
    echo "Backing up $dst -> $backup"
    mv -T -- "$dst" "$backup"
  fi
  if ! ln -sT -- "$src" "$dst"; then
    if [ -n "$backup" ] && [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
      mv -T -- "$backup" "$dst"
    fi
    return 1
  fi
  echo "Linked $dst -> $src"
}

if [ "$WITH_PACKAGES" -eq 1 ]; then
  echo "==> Installing Hyprland packages from packages.txt..."
  mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/packages.txt")
  sudo pacman -S --needed "${pkgs[@]}"
  sudo systemctl enable --now earlyoom.service bluetooth.service
fi

# With no flags, link the desktop configs using already installed tools.
if [ "$WITH_DEV" -eq 0 ] || [ "$WITH_PACKAGES" -eq 1 ] || [ "$WITH_DUNST" -eq 1 ]; then
  mkdir -p "$CONFIG_DIR/hypr" "$CONFIG_DIR/waybar" "$CONFIG_DIR/rofi" "$HOME/Pictures/Screenshots"

  # Hyprland configs (link files individually so local.lua & wallpaper.png stay untracked)
  link_item "$REPO_DIR/hypr/hyprland.lua"   "$CONFIG_DIR/hypr/hyprland.lua"
  link_item "$REPO_DIR/hypr/wallpaper-menu.sh" "$CONFIG_DIR/hypr/wallpaper-menu.sh"
  link_item "$REPO_DIR/hypr/power-menu.sh" "$CONFIG_DIR/hypr/power-menu.sh"
  link_item "$REPO_DIR/hypr/hypridle.conf"  "$CONFIG_DIR/hypr/hypridle.conf"

  # Waybar & Hyprland-specific rofi theme (won't affect i3's rofi config)
  WAYBAR_CONFIG=$(bash "$REPO_DIR/waybar/layout-menu.sh" prepare)
  link_item "$WAYBAR_CONFIG" "$CONFIG_DIR/waybar/config.jsonc"
  link_item "$REPO_DIR/waybar/layout-menu.sh" "$CONFIG_DIR/waybar/layout-menu.sh"
  link_item "$REPO_DIR/rofi/hypr.rasi"      "$CONFIG_DIR/rofi/hypr.rasi"
  link_item "$REPO_DIR/rofi/power.rasi"     "$CONFIG_DIR/rofi/power.rasi"
  link_item "$REPO_DIR/gtk/Zen-Hypr" "${XDG_DATA_HOME:-$HOME/.local/share}/themes/Zen-Hypr"

  if [ "$WITH_DUNST" -eq 1 ]; then
    link_item "$REPO_DIR/dunst/dunstrc" "$CONFIG_DIR/dunst/dunstrc"
  fi

  # Install the bundled wallpaper when there is no usable local wallpaper.
  WALLPAPER_LINK="$CONFIG_DIR/hypr/wallpaper.png"
  if [ ! -e "$WALLPAPER_LINK" ]; then
    ln -sfnT "$REPO_DIR/hypr/slate-wallpaper.png" "$WALLPAPER_LINK"
    echo "Linked bundled Slate wallpaper"
  fi

  # Hyprpaper's default template uses ~/.config. Render the actual path
  # when the user has chosen an alternate XDG config directory.
  if [ "$CONFIG_DIR" = "$HOME/.config" ]; then
    link_item "$REPO_DIR/hypr/hyprpaper.conf" "$CONFIG_DIR/hypr/hyprpaper.conf"
  else
    HYPRPAPER_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/zen-hypr"
    mkdir -p "$HYPRPAPER_DIR"
    HYPRPAPER_TEMP=$(mktemp "$HYPRPAPER_DIR/hyprpaper.XXXXXX")
    while IFS= read -r line; do
      case "$line" in
        "    path = "*) printf '    path = %s\n' "$WALLPAPER_LINK" ;;
        *) printf '%s\n' "$line" ;;
      esac
    done < "$REPO_DIR/hypr/hyprpaper.conf" > "$HYPRPAPER_TEMP"
    mv -fT "$HYPRPAPER_TEMP" "$HYPRPAPER_DIR/hyprpaper.conf"
    link_item "$HYPRPAPER_DIR/hyprpaper.conf" "$CONFIG_DIR/hypr/hyprpaper.conf"
  fi

  # Generate local accents without modifying the bundled source themes.
  THEME_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/zen-hypr/theme"
  if command -v python >/dev/null && python "$REPO_DIR/hypr/wallpaper-palette.py" "$WALLPAPER_LINK"; then
    link_item "$THEME_DIR/waybar.css" "$CONFIG_DIR/waybar/style.css"
    link_item "$THEME_DIR/dunstrc" "$CONFIG_DIR/dunst/zen-hypr.conf"
    link_item "$THEME_DIR/hyprlock.conf" "$CONFIG_DIR/hypr/hyprlock.conf"
  else
    echo "Using static theme. Install the desktop packages to enable wallpaper accents."
    link_item "$REPO_DIR/waybar/style.css" "$CONFIG_DIR/waybar/style.css"
    link_item "$REPO_DIR/dunst/dunstrc" "$CONFIG_DIR/dunst/zen-hypr.conf"
    link_item "$REPO_DIR/hypr/hyprlock.conf" "$CONFIG_DIR/hypr/hyprlock.conf"
  fi
fi

if [ "$WITH_DEV" -eq 1 ]; then
  echo "==> Installing dev & CLI tools from dev-packages.txt..."
  mapfile -t dev_pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/dev-packages.txt")
  sudo pacman -S --needed "${dev_pkgs[@]}"

  # Enable Docker daemon and allow non-root docker usage (effective next login)
  sudo systemctl enable --now docker
  sudo usermod -aG docker "$(id -un)"

  # Optional AUR packages if yay or paru is installed
  if [ -f "$REPO_DIR/aur-packages.txt" ]; then
    mapfile -t aur_pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/aur-packages.txt")
    if [ "${#aur_pkgs[@]}" -gt 0 ]; then
      if command -v yay >/dev/null 2>&1; then
        yay -S --needed "${aur_pkgs[@]}" || echo "Warning: optional AUR install failed. Continuing with the dev configs." >&2
      elif command -v paru >/dev/null 2>&1; then
        paru -S --needed "${aur_pkgs[@]}" || echo "Warning: optional AUR install failed. Continuing with the dev configs." >&2
      else
        echo "Note: install yay/paru to install optional AUR packages: ${aur_pkgs[*]}"
      fi
    fi
  fi

  # Link safe, zero-secret dev configs
  link_item "$REPO_DIR/ghostty/config"       "$CONFIG_DIR/ghostty/config"
  link_item "$REPO_DIR/starship/starship.toml" "$CONFIG_DIR/starship.toml"
  link_item "$REPO_DIR/lazygit/config.yml"   "$CONFIG_DIR/lazygit/config.yml"
  link_item "$REPO_DIR/git/config"           "$CONFIG_DIR/git/config"
  link_item "$REPO_DIR/git/ignore"           "$CONFIG_DIR/git/ignore"

  # Link the shell snippet under XDG config so custom clone paths work.
  link_item "$REPO_DIR/shell/bashrc-zen.sh" "$CONFIG_DIR/zen-hypr/bashrc.sh"
  BASHRC_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/zen-hypr/bashrc.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/zen-hypr/bashrc.sh"'
  LEGACY_BASHRC_LINE='[ -f "$HOME/Projects/zen-hypr/shell/bashrc-zen.sh" ] && source "$HOME/Projects/zen-hypr/shell/bashrc-zen.sh"'
  touch "$HOME/.bashrc"
  if grep -Fxq -- "$LEGACY_BASHRC_LINE" "$HOME/.bashrc"; then
    sed --follow-symlinks -i '/^\[ -f "\$HOME\/Projects\/zen-hypr\/shell\/bashrc-zen\.sh" \] \&\& source "\$HOME\/Projects\/zen-hypr\/shell\/bashrc-zen\.sh"$/d' "$HOME/.bashrc"
  fi
  if ! grep -Fxq -- "$BASHRC_LINE" "$HOME/.bashrc"; then
    printf "\n# zen-hypr shell setup\n%s\n" "$BASHRC_LINE" >> "$HOME/.bashrc"
    echo "Added zen-hypr source line to ~/.bashrc"
  fi
fi

echo ""
echo "Done!"
if [ "$WITH_DEV" -eq 0 ] || [ "$WITH_PACKAGES" -eq 1 ] || [ "$WITH_DUNST" -eq 1 ]; then
  echo "Optional machine overrides: cp $REPO_DIR/hypr/local.lua.example $CONFIG_DIR/hypr/local.lua"
fi
if [ "$WITH_DEV" -eq 1 ]; then
  echo "After login, set your git identity (kept out of the public repo):"
  echo "  git config --file ~/.config/git/local user.name \"Your Name\""
  echo "  git config --file ~/.config/git/local user.email \"you@example.com\""
  echo "And log in once to CLI tools: gh auth login && glab auth login"
fi
