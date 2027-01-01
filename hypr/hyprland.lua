-- Clean, minimal Hyprland 0.57+ Lua configuration
-- Portable across machines: put machine-specific monitors/GPU env in ~/.config/hypr/local.lua

local home = os.getenv("HOME") or ""
local config_home = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")
local accent = "9ca989"
local accent_file = io.open(config_home .. "/hypr/wallpaper-accent", "r")
if accent_file then
    local color = accent_file:read("*l")
    accent_file:close()
    if color and #color == 6 and color:match("^%x+$") then
        accent = color
    end
end

------------------
---- PROGRAMS ----
------------------

local terminal    = "ghostty --window-decoration=none --gtk-titlebar=false --background-opacity=0.92 --background-blur=false --background=191a17 --foreground=e9e6dc --window-padding-x=8 --window-padding-y=6 --window-padding-balance=equal --window-padding-color=extend-always"
local fileManager = "env GTK_THEME=Zen-Hypr thunar"
local launcher    = 'rofi -show drun -config "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/hypr.rasi"'
local browser = [=[
if command -v brave-origin >/dev/null 2>&1; then
    exec brave-origin
fi
desktop=$(xdg-settings get default-web-browser)
if [ -n "$desktop" ]; then
    exec gtk-launch "$desktop"
fi
notify-send "Browser unavailable" "Install a browser or set a default web browser."
]=]
local clipboard = [=[
entry=$(cliphist list | rofi -dmenu -i -no-custom -config "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/hypr.rasi" \
    -theme-str 'window { width: 620px; } entry { placeholder: "Search clipboard"; } listview { lines: 8; } element { children: [element-text]; }') &&
    [ -n "$entry" ] && printf '%s\n' "$entry" | cliphist decode | wl-copy
]=]
local keybinds = [=[
hyprctl -j binds | jq -r '
    def has_modifier($bit): ((.modmask / $bit | floor) % 2) == 1;
    def shortcut:
        [
          (if has_modifier(64) then "Super" else empty end),
          (if has_modifier(4) then "Ctrl" else empty end),
          (if has_modifier(8) then "Alt" else empty end),
          (if has_modifier(1) then "Shift" else empty end),
          (if has_modifier(2) then "Caps Lock" else empty end),
          (if has_modifier(16) then "Mod2" else empty end),
          (if has_modifier(32) then "Mod3" else empty end),
          (if has_modifier(128) then "Mod5" else empty end),
          (if .key == "comma" then ","
           elif .key == "period" then "."
           elif .key == "bracketleft" then "["
           elif .key == "bracketright" then "]"
           elif .key == "mouse:272" then "Left mouse"
           elif .key == "mouse:273" then "Right mouse"
           elif .key == "mouse_up" then "Scroll up"
           elif .key == "mouse_down" then "Scroll down"
           elif (.key // "") != "" then .key
           else "Keycode \(.keycode)" end)
        ] | join(" + ");
    .[] | (.submap // "") as $mode
        | "\(if $mode == "" or $mode == "reset" then "" else "[\($mode)] " end)\(shortcut)    —    \(if (.description // "") != "" then .description
        else [.dispatcher, .arg] | map(select(. != null and . != "")) | join(" ") end)"
' | rofi -dmenu -i -no-custom -config "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/hypr.rasi" \
    -theme-str 'window { width: 680px; } entry { placeholder: "Find a shortcut"; } listview { lines: 10; } element { children: [element-text]; }' >/dev/null
]=]
local shotRegion = [=[
region=$(slurp) &&
    [ -n "$region" ] &&
    mkdir -p "$HOME/Pictures/Screenshots" &&
    grim -g "$region" - | satty -f - \
        -o "$HOME/Pictures/Screenshots/shot-$(date +%Y%m%d-%H%M%S).png" \
        --copy-command wl-copy --early-exit all
]=]
local shotFull    = "mkdir -p ~/Pictures/Screenshots && f=~/Pictures/Screenshots/shot-$(date +%Y%m%d-%H%M%S).png && grim \"$f\" && wl-copy < \"$f\" && notify-send 'Screenshot saved' \"$f\""

------------------
---- MONITORS ----
------------------

-- Auto-detect any monitor cleanly (override per-machine in local.lua)
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE")
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("waybar")
    hl.exec_cmd('hyprpaper --config "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprpaper.conf"')
    hl.exec_cmd("hypridle")
    hl.exec_cmd('dunst --config "${XDG_CONFIG_HOME:-$HOME/.config}/dunst/zen-hypr.conf"')
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("blueman-applet")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in           = 4,
        gaps_out          = 8,
        border_size       = 1,
        resize_on_border  = true,
        allow_tearing     = false,
        layout            = "dwindle",
        col = {
            active_border   = "rgba(" .. accent .. "ff)",
            inactive_border = "rgba(404238ff)",
        },
    },

    decoration = {
        rounding         = 7,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Disabled to keep RAM, GPU usage, and 144Hz latency minimal
        shadow = {
            enabled = false,
        },
        blur = {
            enabled = false,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },

    debug = {
        vfr = true,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll = false,
            tap_to_click   = true,
        },
    },
})

-- Crisp, fast animations
hl.curve("fastOut", { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.animation({ leaf = "global",     enabled = true, speed = 4, bezier = "fastOut" })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "fastOut", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "fastOut", style = "popin 90%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2, bezier = "fastOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "fastOut", style = "slide" })

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

---------------------
---- KEYBINDINGS ----
---------------------

local mod = "SUPER"
local powerMenu = 'bash "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/power-menu.sh"'

-- System controls
hl.bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd(powerMenu), { description = "Open power menu" })
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd(powerMenu .. " logout"), { description = "Confirm logout" })

-- Core apps
hl.bind(mod .. " + F3", hl.dsp.exec_cmd('bash "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/wallpaper-menu.sh"'), { description = "Choose wallpaper" })
hl.bind(mod .. " + F2", hl.dsp.exec_cmd('bash "${XDG_CONFIG_HOME:-$HOME/.config}/waybar/layout-menu.sh"'), { description = "Choose Waybar layout" })
hl.bind(mod .. " + F1", hl.dsp.exec_cmd(keybinds), { description = "Show keyboard shortcuts" })
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal), { description = "Open Ghostty" })
hl.bind(mod .. " + Space",  hl.dsp.exec_cmd(launcher), { description = "Open application launcher" })
hl.bind(mod .. " + B",      hl.dsp.exec_cmd(browser), { description = "Open web browser" })
hl.bind(mod .. " + E",      hl.dsp.exec_cmd(fileManager), { description = "Open Thunar" })
hl.bind(mod .. " + V",      hl.dsp.exec_cmd(clipboard), { description = "Open clipboard history" })

-- Window management
hl.bind(mod .. " + Q",         hl.dsp.window.close(), { description = "Close window" })
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen({ mode = 0 }), { description = "Toggle fullscreen" })
hl.bind(mod .. " + T",         hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating" })
hl.bind(mod .. " + S",         hl.dsp.layout("togglesplit"), { description = "Toggle split direction" })
hl.bind(mod .. " + P",         hl.dsp.window.pseudo(), { description = "Toggle pseudo-tiling" })
hl.bind(mod .. " + Escape",    hl.dsp.exec_cmd("pidof hyprlock || hyprlock"), { description = "Lock screen" })

-- Focus (Vim keys + Arrows)
hl.bind(mod .. " + H",     hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
hl.bind(mod .. " + J",     hl.dsp.focus({ direction = "down" }), { description = "Focus down" })
hl.bind(mod .. " + K",     hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
hl.bind(mod .. " + L",     hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }), { description = "Focus down" })
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })

-- Swap/move windows (Vim keys + Arrows)
hl.bind(mod .. " + SHIFT + H",     hl.dsp.window.swap({ direction = "left" }), { description = "Swap window left" })
hl.bind(mod .. " + SHIFT + J",     hl.dsp.window.swap({ direction = "down" }), { description = "Swap window down" })
hl.bind(mod .. " + SHIFT + K",     hl.dsp.window.swap({ direction = "up" }), { description = "Swap window up" })
hl.bind(mod .. " + SHIFT + L",     hl.dsp.window.swap({ direction = "right" }), { description = "Swap window right" })
hl.bind(mod .. " + SHIFT + left",  hl.dsp.window.swap({ direction = "left" }), { description = "Swap window left" })
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.swap({ direction = "down" }), { description = "Swap window down" })
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.swap({ direction = "up" }), { description = "Swap window up" })
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.swap({ direction = "right" }), { description = "Swap window right" })

-- Keep the first five workspaces available in Waybar even when empty.
for i = 1, 5 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end

-- Workspaces 1..10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }), { description = "Switch to workspace " .. i })
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Move window to workspace " .. i })
end

hl.bind(mod .. " + comma",          hl.dsp.focus({ workspace = "e-1" }), { description = "Switch one workspace left" })
hl.bind(mod .. " + period",         hl.dsp.focus({ workspace = "e+1" }), { description = "Switch one workspace right" })

hl.bind(mod .. " + Tab",        hl.dsp.focus({ workspace = "previous" }), { description = "Switch to previous workspace" })
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Switch to next workspace" })
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { description = "Switch to previous workspace" })

-- Scratchpad workspace
hl.bind(mod .. " + grave",         hl.dsp.workspace.toggle_special("scratch"), { description = "Toggle scratchpad" })
hl.bind(mod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:scratch" }), { description = "Move window to scratchpad" })

-- Direct width controls and a mode for resizing in either direction.
local resize_step = 32
hl.bind(mod .. " + SHIFT + bracketleft",
    hl.dsp.window.resize({ x = -resize_step, y = 0, relative = true }),
    { repeating = true, description = "Make window narrower" })
hl.bind(mod .. " + SHIFT + bracketright",
    hl.dsp.window.resize({ x = resize_step, y = 0, relative = true }),
    { repeating = true, description = "Make window wider" })

-- Resize mode keeps the directional controls on single keys.
hl.bind(mod .. " + R", hl.dsp.submap("resize"), { description = "Enter resize mode (Esc to finish)" })

hl.define_submap("resize", function()
    local directions = {
        { keys = { "H", "left" },  x = -resize_step, y = 0,     description = "Make window narrower" },
        { keys = { "L", "right" }, x = resize_step,  y = 0,     description = "Make window wider" },
        { keys = { "K", "up" },    x = 0,     y = -resize_step, description = "Make window shorter" },
        { keys = { "J", "down" },  x = 0,     y = resize_step,  description = "Make window taller" },
    }

    for _, direction in ipairs(directions) do
        for _, key in ipairs(direction.keys) do
            hl.bind(key, hl.dsp.window.resize({ x = direction.x, y = direction.y, relative = true }),
                { repeating = true, description = direction.description })
        end
    end
    hl.bind("Escape", hl.dsp.submap("reset"), { description = "Exit resize mode" })
end)

-- Mouse move / resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, description = "Drag window" })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window" })

-- Screenshots (region opens satty, Shift+Print saves full screen)
hl.bind("Print",         hl.dsp.exec_cmd(shotRegion), { description = "Capture a region" })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(shotFull), { description = "Capture full screen" })

-- Notifications
hl.bind(mod .. " + SHIFT + comma",  hl.dsp.exec_cmd("dunstctl close"), { description = "Dismiss current notification" })
hl.bind(mod .. " + SHIFT + period", hl.dsp.exec_cmd("dunstctl close-all"), { description = "Dismiss all notifications" })
hl.bind(mod .. " + N", hl.dsp.exec_cmd("dunstctl history-pop"), { description = "Show last notification" })

-- Volume, brightness & media
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true, description = "Raise volume" })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true, description = "Lower volume" })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true, description = "Toggle mute" })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true, description = "Toggle microphone mute" })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true, description = "Raise brightness" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true, description = "Lower brightness" })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                 { locked = true, description = "Next track" })
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true, description = "Play or pause" })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true, description = "Play or pause" })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                             { locked = true, description = "Previous track" })

----------------------
---- WINDOW RULES ----
----------------------

hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name        = "wallpaper-picker",
    match       = { title = "^zen-hypr Wallpaper Picker$" },
    float       = true,
    center      = true,
    border_size = 0,
    rounding    = 16,
})

hl.window_rule({
    name        = "borderless-ghostty",
    match       = { class = "^(com\\.mitchellh\\.ghostty|ghostty)$" },
    border_size = 0,
})

hl.window_rule({
    name  = "float-pavucontrol",
    match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol)$" },
    float = true,
})

hl.window_rule({
    name  = "float-blueman",
    match = { class = "^(blueman-manager)$" },
    float = true,
})

hl.window_rule({
    name  = "float-nm-editor",
    match = { class = "^(nm-connection-editor)$" },
    float = true,
})

hl.window_rule({
    name  = "float-satty",
    match = { class = "^(com\\.gabm\\.satty)$" },
    float = true,
})

hl.window_rule({
    name  = "float-seahorse",
    match = { class = "^(org\\.gnome\\.seahorse\\.Application|seahorse)$" },
    float = true,
})

----------------------------------
---- OPTIONAL LOCAL OVERRIDES ----
----------------------------------

-- Load machine-specific config (~/.config/hypr/local.lua) if present
local local_config = config_home .. "/hypr/local.lua"
local local_file = io.open(local_config, "r")
if local_file then
    local_file:close()
    dofile(local_config)
end
