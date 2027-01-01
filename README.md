# zen-hypr

A minimal Hyprland (`0.57+` Lua) desktop and optional developer tools for Arch Linux. The wallpaper browser and palette generator run on demand.

## Fresh Arch PC install

Install Arch with the Minimal profile, a regular user with sudo access,
NetworkManager, and PipeWire. Run the installer as that user on an updated
system. On a TTY, launch the desktop with `start-hyprland`. The desktop installer
enables Bluetooth and EarlyOOM.

### One-line install (desktop + dev tools + configs)
```bash
(set -o pipefail; curl -fsSL https://raw.githubusercontent.com/Sagar-Tarak/zen-hypr/main/bootstrap.sh | bash)
```

### Manual install
```bash
git clone https://github.com/Sagar-Tarak/zen-hypr.git ~/Projects/zen-hypr
cd ~/Projects/zen-hypr
chmod +x install.sh
./install.sh --all        # Hyprland + dev tools + dunst + configs
# or pick only what you want:
./install.sh --packages                # Desktop only, with session-specific notifications
./install.sh --dev                     # Dev/CLI tools + shell/git/ghostty configs
```

After installing, set your local git identity (not stored in this public repo):
```bash
git config --file ~/.config/git/local user.name "Your Name"
git config --file ~/.config/git/local user.email "you@example.com"
gh auth login
glab auth login
```

### Language runtimes and Bash completion

The Bash config activates mise when it is installed and no nvm setup is present.
Install it separately and choose runtimes as needed:

```bash
sudo pacman -S mise
mise use --global node@lts pnpm@latest
```

The installer leaves runtime versions to you and your projects. Existing nvm
setups keep their current Node and pnpm. For richer Bash tab completion, install
`bash-completion` separately or add it in `archinstall`.

### Wallpapers

Fresh installs use the bundled Slate wallpaper. Put PNG, JPEG, or WebP images
in `~/Pictures/Wallpapers` and press `Super+F3` to open the preview and filmstrip.
Use Left and Right to browse, `/` to search, and Enter to apply. The picker applies
the image to all active monitors, saves the selection for the next login, and
updates the desktop accent colors. The dark backgrounds stay fixed.

Optional per-machine overrides (monitors, refresh rate, GPU env):
```bash
cp hypr/local.lua.example ~/.config/hypr/local.lua
```

## Keybindings

Super is the Windows key. Press `Super+F1` to search the active keybindings.

### Apps and appearance

| Shortcut | Action |
|---|---|
| `Super+Enter` | Open Ghostty |
| `Super+Space` | Open the app launcher |
| `Super+B` | Open the web browser |
| `Super+E` | Open Thunar |
| `Super+V` | Open clipboard history |
| `Super+F1` | Search keybindings |
| `Super+F2` | Select and save a Waybar style |
| `Super+F3` | Select and save a wallpaper |

### Windows and workspaces

| Shortcut | Action |
|---|---|
| `Super+H/J/K/L` or `Super+←/↓/↑/→` | Focus left/down/up/right |
| `Super+Shift+H/J/K/L` or `Super+Shift+←/↓/↑/→` | Swap windows in that direction |
| `Super+Shift+[` / `Super+Shift+]` | Make the focused window narrower / wider. Hold to repeat. |
| `Super+R` | Enter resize mode. Use arrows or H/J/K/L, then Esc to finish. |
| `Super+Left Mouse Drag` / `Super+Right Mouse Drag` | Move / resize the window |
| `Super+Q` | Close the focused window |
| `Super+F` / `Super+T` | Toggle fullscreen / floating |
| `Super+S` / `Super+P` | Toggle split direction / pseudo-tiling |
| `Super+1` through `Super+0` | Switch to workspace 1–10 |
| `Super+Shift+1` through `Super+Shift+0` | Move the focused window to workspace 1–10 |
| `Super+,` / `Super+.` | Switch one workspace left / right |
| `Super+Tab` | Return to the last-used workspace |
| `Super+Scroll Up` / `Super+Scroll Down` | Switch to the previous / next workspace |
| Three-finger horizontal swipe | Switch workspaces |
| `` Super+` `` / `` Super+Shift+` `` | Toggle the scratchpad / move the focused window to it |

### Notifications and system controls

| Shortcut | Action |
|---|---|
| `Super+Shift+,` / `Super+Shift+.` | Dismiss the current / all visible notifications |
| `Super+N` | Show the last notification |
| `Print` | Capture a region and open Satty |
| `Shift+Print` | Save a full screenshot to `~/Pictures/Screenshots/` and copy it to the clipboard |
| `Super+Shift+P` | Open the power menu |
| `Super+Esc` | Lock the screen |
| `Super+Shift+E` | Open the logout confirmation |
| Dedicated audio keys | Adjust volume, mute speakers, or mute the mic |
| Dedicated brightness keys | Adjust screen brightness |
| Dedicated media keys | Previous track, play/pause, or next track |

Press `Super+Shift+P` to open the menu and lock, suspend, log out, restart, or shut
down. Log out, restart, and shut down ask
for confirmation, with Cancel selected by default. Press Esc to close either menu.

## Waybar styles

Use `Super+F2` to switch styles. The selection is saved locally for the next session.
Left-click the bell to toggle Do Not Disturb. Right-click it to reopen the last notification.

| Style | Appearance |
|---|---|
| Floating Wide | Wide, floating Smoke Glass capsule |
| Centered | 480 px Smoke Glass capsule |
| Sumi Ink | 440 px matte charcoal capsule |
| Warm Stone | Warm gray bar flush with the top edge |

## Structure
- `packages.txt` — minimal Hyprland desktop stack (official Arch repos)
- `dev-packages.txt` — editors, Git, containers, PostgreSQL client, shell and media tools
- `aur-packages.txt` — optional Brave Origin package (installed if yay or paru is available)
- `install.sh` — idempotent symlink installer with automatic backups
- `bootstrap.sh` — one-line curl installer for fresh Arch PCs
- `hypr/` — `hyprland.lua` (`0.57+`), `hyprpaper.conf` (`0.8+`), `hyprlock.conf`, `hypridle.conf`, `local.lua.example`
- `waybar/` — shared bar modules, four styles and the layout picker
- `rofi/hypr.rasi` — Wayland launcher theme with wallpaper accents
- `gtk/Zen-Hypr/` — GTK 3 theme used when opening Thunar with `Super+E`
- `dunst/dunstrc` — minimal notification config
- `ghostty/`, `starship/`, `lazygit/`, `git/`, `shell/` — zero-secret dev configs
