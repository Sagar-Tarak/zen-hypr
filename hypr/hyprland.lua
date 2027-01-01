-- Clean, minimal Hyprland 0.57+ Lua configuration
-- Portable across machines: put machine-specific monitors/GPU env in ~/.config/hypr/local.lua

local home = os.getenv("HOME") or ""

------------------
---- PROGRAMS ----
------------------

local terminal    = "ghostty"
local fileManager = "thunar"
local launcher    = "rofi -show drun -config ~/.config/rofi/hypr.rasi"
local browser     = "command -v brave-origin >/dev/null 2>&1 && brave-origin || xdg-open https://"
local clipboard   = "cliphist list | rofi -dmenu -p 'Clipboard' -config ~/.config/rofi/hypr.rasi | cliphist decode | wl-copy"
local shotRegion  = "mkdir -p ~/Pictures/Screenshots && grim -g \"$(slurp)\" - | satty -f - -o ~/Pictures/Screenshots/shot-$(date +%Y%m%d-%H%M%S).png --copy-command wl-copy --early-exit all"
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
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("dunst")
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
        border_size       = 2,
        resize_on_border  = true,
        allow_tearing     = false,
        layout            = "dwindle",
        col = {
            active_border   = { colors = { "rgba(7aa2f7ee)", "rgba(7dcfffee)" }, angle = 45 },
            inactive_border = "rgba(414868aa)",
        },
    },

    decoration = {
        rounding         = 8,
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

-- Core apps
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + Space",  hl.dsp.exec_cmd(launcher))
hl.bind(mod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mod .. " + V",      hl.dsp.exec_cmd(clipboard))

-- Window management
hl.bind(mod .. " + Q",         hl.dsp.window.close())
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen({ mode = 0 }))
hl.bind(mod .. " + T",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + S",         hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + P",         hl.dsp.window.pseudo())
hl.bind(mod .. " + Escape",    hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())

-- Focus (Vim keys + Arrows)
hl.bind(mod .. " + H",     hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + J",     hl.dsp.focus({ direction = "down" }))
hl.bind(mod .. " + K",     hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + L",     hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))

-- Swap/move windows (Vim keys + Arrows)
hl.bind(mod .. " + SHIFT + H",     hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + SHIFT + J",     hl.dsp.window.swap({ direction = "down" }))
hl.bind(mod .. " + SHIFT + K",     hl.dsp.window.swap({ direction = "up" }))
hl.bind(mod .. " + SHIFT + L",     hl.dsp.window.swap({ direction = "right" }))
hl.bind(mod .. " + SHIFT + left",  hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.window.swap({ direction = "down" }))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.window.swap({ direction = "up" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.swap({ direction = "right" }))

-- Workspaces 1..10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + Tab",        hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad workspace
hl.bind(mod .. " + grave",         hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:scratch" }))

-- Mouse move / resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshots (region opens satty, Shift+Print saves full screen)
hl.bind("Print",         hl.dsp.exec_cmd(shotRegion))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(shotFull))

-- Volume, brightness & media
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                 { locked = true })
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                             { locked = true })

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
package.path = home .. "/.config/hypr/?.lua;" .. package.path
pcall(require, "local")
