# zen-hypr

Clean, minimal, **low-RAM** (~600–900 MB idle) Hyprland (`0.57+` Lua) + everyday dev setup for Arch Linux — no Omarchy bloat.

## Fresh Arch PC install

### One-line install (desktop + dev tools + configs)
```bash
curl -fsSL https://raw.githubusercontent.com/Sagar-Tarak/zen-hypr/main/bootstrap.sh | bash
```

### Manual install
```bash
git clone https://github.com/Sagar-Tarak/zen-hypr.git ~/Projects/zen-hypr
cd ~/Projects/zen-hypr
chmod +x install.sh
./install.sh --all        # Hyprland + dev tools + dunst + configs
# or pick only what you want:
./install.sh --packages --with-dunst   # Desktop only
./install.sh --dev                     # Dev/CLI tools + shell/git/ghostty configs
```

After installing, set your local git identity (not stored in this public repo):
```bash
git config --file ~/.config/git/local user.name "Your Name"
git config --file ~/.config/git/local user.email "you@example.com"
gh auth login
glab auth login
```

Optional per-machine overrides (monitors, refresh rate, GPU env):
```bash
cp hypr/local.lua.example ~/.config/hypr/local.lua
```

## Keybinds (`Super` = `Mod4`)
| Key | Action |
|---|---|
| `Super + Enter` | Open terminal (`ghostty`) |
| `Super + Space` | App launcher (`rofi`) |
| `Super + V` | Clipboard history (`cliphist`) |
| `Super + B` | Browser (`brave-origin`) |
| `Super + E` | File manager (`thunar`) |
| `Super + Q` | Close window |
| `Super + F` | Fullscreen |
| `Super + T` | Toggle floating |
| `Super + S` | Toggle split |
| `Super + H/J/K/L` (or Arrows) | Focus window |
| `Super + Shift + H/J/K/L` | Swap window |
| `Super + 1..9, 0` | Switch workspace 1..10 |
| `Super + Shift + 1..9, 0` | Move window to workspace |
| `Super + \`` / `Super + Shift + \`` | Toggle / move to scratchpad |
| `Super + Tab` | Previous workspace |
| `Super + Esc` | Lock screen (`hyprlock`) |
| `Super + Shift + E` | Exit Hyprland |
| `Print` | Region screenshot → `satty` + clipboard |
| `Shift + Print` | Full screenshot → `~/Pictures/Screenshots/` + clipboard |

## Structure
- `packages.txt` — minimal Hyprland desktop stack (official Arch repos)
- `dev-packages.txt` — everyday dev/CLI tools (`neovim`, `zed`, `docker`, `git-delta`, `gh`, `glab`, `lazygit`, `lazydocker`, `starship`, `fzf`, `fd`, `ripgrep`, `eza`, `bat`, `zoxide`, `tmux`, `jq`, `btop`, `obsidian`, `zathura`, `mpv`, etc.)
- `aur-packages.txt` — optional AUR (`brave-origin-bin`, auto-installed if `yay`/`paru` is present)
- `install.sh` — idempotent symlink installer with automatic backups
- `bootstrap.sh` — one-line curl installer for fresh Arch PCs
- `hypr/` — `hyprland.lua` (`0.57+`), `hyprpaper.conf` (`0.8+`), `hyprlock.conf`, `hypridle.conf`, `local.lua.example`
- `waybar/` — slim Tokyo-Night bar (`config.jsonc`, `style.css`)
- `rofi/hypr.rasi` — standalone Wayland rofi theme
- `dunst/dunstrc` — minimal notification config
- `ghostty/`, `starship/`, `lazygit/`, `git/`, `shell/` — zero-secret dev configs
