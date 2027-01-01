#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
WITH_PACKAGES=0
WITH_DUNST=0
BACKUP_SUFFIX=".bak.$(date +%Y%m%d-%H%M%S)"

for arg in "$@"; do
  case "$arg" in
    --packages) WITH_PACKAGES=1 ;;
    --with-dunst) WITH_DUNST=1 ;;
    -h|--help)
      echo "Usage: ./install.sh [--packages] [--with-dunst]"
      echo "  --packages    Install packages from packages.txt via pacman"
      echo "  --with-dunst  Also symlink dunst/dunstrc (for fresh Arch installs)"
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
  echo "Installing packages from packages.txt..."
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
echo "Done! Optional: copy $REPO_DIR/hypr/local.lua.example to $CONFIG_DIR/hypr/local.lua for machine-specific monitors/GPU env."
