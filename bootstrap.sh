#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/Sagar-Tarak/zen-hypr.git"
TARGET_DIR="${ZEN_HYPR_DIR:-$HOME/Projects/zen-hypr}"

echo "==> zen-hypr bootstrap"

if ! command -v pacman >/dev/null 2>&1; then
  echo "Error: pacman not found. zen-hypr is built for Arch Linux." >&2
  exit 1
fi

if ! ( : </dev/tty ) 2>/dev/null; then
  echo "Error: run the installer from a logged-in terminal so pacman can prompt." >&2
  exit 1
fi

if ! command -v git >/dev/null 2>&1; then
  echo "==> Installing git..."
  sudo pacman -S --needed git </dev/tty
fi

if [ -d "$TARGET_DIR/.git" ]; then
  echo "==> Updating existing repo at $TARGET_DIR..."
  git -C "$TARGET_DIR" pull --ff-only
else
  echo "==> Cloning $REPO_URL -> $TARGET_DIR..."
  mkdir -p "$(dirname "$TARGET_DIR")"
  git clone "$REPO_URL" "$TARGET_DIR"
fi

echo "==> Running install.sh --all (Hyprland + dev tools + configs)..."
bash "$TARGET_DIR/install.sh" --all </dev/tty

echo ""
echo "==> zen-hypr installed! Log in on a TTY and run start-hyprland, or choose Hyprland in a compatible login manager."
