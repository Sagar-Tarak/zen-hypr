#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
WITH_PACKAGES=0
WITH_DEV=0
WITH_DUNST=0
BACKUP_SUFFIX=".bak.$(date +%Y%m%d-%H%M%S)"

for arg in "$@"; do
  case "$arg" in
    --packages) WITH_PACKAGES=1 ;;
    --dev) WITH_DEV=1 ;;
    --with-dunst) WITH_DUNST=1 ;;
    --all) WITH_PACKAGES=1; WITH_DEV=1; WITH_DUNST=1 ;;
    -h|--help)
      echo "Usage: ./install.sh [--packages] [--dev] [--with-dunst] [--all]"
      echo "  --packages    Install minimal Hyprland packages (packages.txt) & enable earlyoom"
      echo "  --dev         Install dev/CLI tools (dev-packages.txt), enable docker, link dev configs"
      echo "  --with-dunst  Also symlink dunst/dunstrc (for fresh Arch installs)"
      echo "  --all         Same as --packages --dev --with-dunst"
      exit 0
      ;;
  esac
done

link_item() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then
    echo "Backing up $dst -> ${dst}${BACKUP_SUFFIX}"
    mv "$dst" "${dst}${BACKUP_SUFFIX}"
  elif [ -L "$dst" ]; then
    rm -f "$dst"
  fi
  ln -s "$src" "$dst"
  echo "Linked $dst -> $src"
}

if [ "$WITH_PACKAGES" -eq 1 ]; then
  echo "==> Installing Hyprland packages from packages.txt..."
  mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/packages.txt")
  sudo pacman -S --needed "${pkgs[@]}"
  sudo systemctl enable --now earlyoom
fi

mkdir -p "$CONFIG_DIR/hypr" "$CONFIG_DIR/waybar" "$CONFIG_DIR/rofi" "$HOME/Pictures/Screenshots"

# Hyprland configs (link files individually so local.lua & wallpaper.png stay untracked)
link_item "$REPO_DIR/hypr/hyprland.lua"   "$CONFIG_DIR/hypr/hyprland.lua"
link_item "$REPO_DIR/hypr/hyprpaper.conf" "$CONFIG_DIR/hypr/hyprpaper.conf"
link_item "$REPO_DIR/hypr/hyprlock.conf"  "$CONFIG_DIR/hypr/hyprlock.conf"
link_item "$REPO_DIR/hypr/hypridle.conf"  "$CONFIG_DIR/hypr/hypridle.conf"

# Waybar & Hyprland-specific rofi theme (won't affect i3's rofi config)
link_item "$REPO_DIR/waybar/config.jsonc" "$CONFIG_DIR/waybar/config.jsonc"
link_item "$REPO_DIR/waybar/style.css"    "$CONFIG_DIR/waybar/style.css"
link_item "$REPO_DIR/rofi/hypr.rasi"      "$CONFIG_DIR/rofi/hypr.rasi"

if [ "$WITH_DUNST" -eq 1 ]; then
  link_item "$REPO_DIR/dunst/dunstrc" "$CONFIG_DIR/dunst/dunstrc"
fi

if [ "$WITH_DEV" -eq 1 ]; then
  echo "==> Installing dev & CLI tools from dev-packages.txt..."
  mapfile -t dev_pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/dev-packages.txt")
  sudo pacman -S --needed "${dev_pkgs[@]}"

  # Enable Docker daemon and allow non-root docker usage (effective next login)
  sudo systemctl enable --now docker
  sudo usermod -aG docker "$USER" || true

  # Optional AUR packages if yay or paru is installed
  if [ -f "$REPO_DIR/aur-packages.txt" ]; then
    mapfile -t aur_pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/aur-packages.txt")
    if [ "${#aur_pkgs[@]}" -gt 0 ]; then
      if command -v yay >/dev/null 2>&1; then
        yay -S --needed "${aur_pkgs[@]}"
      elif command -v paru >/dev/null 2>&1; then
        paru -S --needed "${aur_pkgs[@]}"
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

  # Source shell snippet from ~/.bashrc idempotently
  BASHRC_LINE='[ -f "$HOME/Projects/zen-hypr/shell/bashrc-zen.sh" ] && source "$HOME/Projects/zen-hypr/shell/bashrc-zen.sh"'
  touch "$HOME/.bashrc"
  if ! grep -Fq "shell/bashrc-zen.sh" "$HOME/.bashrc"; then
    printf "\n# zen-hypr shell setup\n%s\n" "$BASHRC_LINE" >> "$HOME/.bashrc"
    echo "Added zen-hypr source line to ~/.bashrc"
  fi
fi

# Wallpaper fallback (uses EndeavourOS wallpaper if present, else Hyprland default)
if [ ! -e "$CONFIG_DIR/hypr/wallpaper.png" ]; then
  for wp in \
    "/usr/share/endeavouros/backgrounds/eos_wallpapers_community/Endy_vector_satelliet.png" \
    "/usr/share/hypr/wall0.png"
  do
    if [ -f "$wp" ]; then
      ln -s "$wp" "$CONFIG_DIR/hypr/wallpaper.png"
      echo "Linked wallpaper -> $wp"
      break
    fi
  done
fi

echo ""
echo "Done!"
echo "Optional machine overrides: cp $REPO_DIR/hypr/local.lua.example $CONFIG_DIR/hypr/local.lua"
if [ "$WITH_DEV" -eq 1 ]; then
  echo "After login, set your git identity (kept out of the public repo):"
  echo "  git config --file ~/.config/git/local user.name \"Your Name\""
  echo "  git config --file ~/.config/git/local user.email \"you@example.com\""
  echo "And log in once to CLI tools: gh auth login && glab auth login"
fi
