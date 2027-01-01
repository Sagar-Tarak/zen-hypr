#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
menu=(rofi -dmenu -no-custom -format i -theme "$config_dir/rofi/power.rasi")

case "${1:-menu}" in
    menu)
        actions=(Lock Suspend 'Log out' Restart 'Shut down' Cancel)
        choice=$(printf '%s\n' "${actions[@]}" | "${menu[@]}" -u 3,4) || exit 0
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

choice=$(printf '%s\n' Cancel "$label" | "${menu[@]}" -selected-row 0 -u 1 \
    -theme-str 'window { width: 300px; } listview { lines: 1; columns: 2; }') || exit 0
[[ "$choice" == 1 ]] || exit 0

case "$action" in
    logout) exec hyprctl dispatch 'hl.dsp.exit()' ;;
    reboot|poweroff) exec systemctl "$action" ;;
esac
