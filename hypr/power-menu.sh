#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
theme='window { width: 420px; } inputbar { children: [prompt]; } prompt { text-color: @accent; font: "Sans Bold 12"; } element { children: [element-text]; }'
menu=(rofi -dmenu -no-custom -format i -config "$config_dir/rofi/hypr.rasi")

case "${1:-menu}" in
    menu)
        actions=(Lock Suspend 'Log out' Restart 'Shut down')
        choice=$(printf '%s\n' "${actions[@]}" | "${menu[@]}" -p 'Power menu' \
            -theme-str "$theme listview { lines: 5; }") || exit 0
        case "$choice" in
            0) action=lock ;;
            1) action=suspend ;;
            2) action=logout ;;
            3) action=reboot ;;
            4) action=poweroff ;;
            *) exit 0 ;;
        esac
        ;;
    logout) action=logout ;;
    *) exit 2 ;;
esac

case "$action" in
    lock)
        if ! pgrep -u "$UID" -x hyprlock >/dev/null; then
            exec hyprlock
        fi
        exit 0
        ;;
    suspend) exec systemctl suspend ;;
    logout) label='Log out' ;;
    reboot) label=Restart ;;
    poweroff) label='Shut down' ;;
esac

choice=$(printf '%s\n' Cancel "$label" | "${menu[@]}" -p "$label?" -selected-row 0 \
    -theme-str "$theme listview { lines: 2; }") || exit 0
[[ "$choice" == 1 ]] || exit 0

case "$action" in
    logout) exec hyprctl dispatch 'hl.dsp.exit()' ;;
    reboot|poweroff) exec systemctl "$action" ;;
esac
