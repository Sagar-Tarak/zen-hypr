# zen-hypr

Clean, minimal, **low-RAM** (~600–900 MB idle) Hyprland (`0.57+` Lua) setup — no Omarchy bloat.

## Fresh Arch PC install

### One-line install
```bash
curl -fsSL https://raw.githubusercontent.com/Sagar-Tarak/zen-hypr/main/bootstrap.sh | bash
```

### Manual install
```bash
git clone https://github.com/Sagar-Tarak/zen-hypr.git ~/Projects/zen-hypr
cd ~/Projects/zen-hypr
chmod +x install.sh
./install.sh --packages --with-dunst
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
- `packages.txt` — minimal official Arch package list
- `install.sh` — idempotent symlink installer with automatic backups
- `hypr/` — `hyprland.lua` (`0.57+`), `hyprpaper.conf` (`0.8+`), `hyprlock.conf`, `hypridle.conf`, `local.lua.example`
- `waybar/` — slim Tokyo-Night bar (`config.jsonc`, `style.css`)
- `rofi/hypr.rasi` — standalone Wayland rofi theme (doesn't touch i3 configs)
- `dunst/dunstrc` — minimal notification config (used with `--with-dunst`)
