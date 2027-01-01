#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zen-hypr/wallpapers"
wallpaper_dir="$HOME/Pictures/Wallpapers"
wallpaper_link="$config_dir/hypr/wallpaper.png"
script_dir="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
bundled_wallpaper="$script_dir/slate-wallpaper.png"

lock_dir="${XDG_RUNTIME_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}}/zen-hypr"
mkdir -p "$lock_dir"
exec {wallpaper_lock}>"$lock_dir/wallpaper.lock"
flock -n "$wallpaper_lock" || exit 0

if selected=$(python "$script_dir/wallpaper-browser.py" \
    "$wallpaper_link" "$bundled_wallpaper" "$wallpaper_dir" "$data_dir"); then
    [[ -r "$selected" ]] || exit 1
else
    status=$?
    if [ "$status" -eq 10 ]; then exit 0; fi
    notify-send 'Wallpaper picker' 'Could not open the wallpaper browser.' || true
    exit "$status"
fi
previous=$(realpath -e -- "$wallpaper_link" 2>/dev/null || true)

if ! monitors=$(hyprctl -j monitors | jq -er 'map(.name) | select(length > 0) | .[]'); then
    notify-send 'Wallpaper unchanged' 'Could not read the active Hyprland monitors.'
    exit 1
fi

# Hyprpaper separates IPC fields with commas. Use a stable alias if needed.
ipc_path() {
    if [[ "$1" != *,* ]]; then
        printf '%s\n' "$1"
        return
    fi
    local alias_dir digest
    alias_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zen-hypr/wallpaper"
    [[ "$alias_dir" != *,* ]] || return 1
    mkdir -p "$alias_dir"
    digest=$(printf '%s' "$1" | sha256sum)
    ln -sfn -- "$1" "$alias_dir/${digest%% *}.${1##*.}"
    printf '%s\n' "$alias_dir/${digest%% *}.${1##*.}"
}

apply_wallpaper() {
    local output=$1 image=$2 response active line expected attempt
    response=$(hyprctl hyprpaper wallpaper "$output,$image,cover" 2>&1) || return 1
    [[ "$response" == ok ]] && return 0
    [[ -z "$response" ]] || return 1

    # Hyprpaper 0.8 can apply successfully without returning text. Verify
    # the monitor assignment before saving the selection or updating colors.
    expected=$(realpath -e -- "$image") || return 1
    for attempt in 1 2 3 4 5; do
        active=$(hyprctl hyprpaper listactive 2>/dev/null) || return 1
        while IFS= read -r line; do
            [[ "$line" == "$output: "* ]] || continue
            if [[ "$(realpath -e -- "${line#*: }" 2>/dev/null)" == "$expected" ]]; then
                return 0
            fi
        done <<< "$active"
        sleep 0.05
    done
    return 1
}

selected_ipc=$(ipc_path "$selected")
previous_ipc=''
if [[ -n "$previous" ]]; then
    previous_ipc=$(ipc_path "$previous")
fi

pending=$(mktemp -d "$config_dir/hypr/.wallpaper.XXXXXX")
trap 'rm -rf -- "$pending"' EXIT
ln -s -- "$selected" "$pending/selection"

changed_outputs=()
restore_wallpaper() {
    local output
    if [[ -n "$previous_ipc" ]]; then
        for output in "${changed_outputs[@]}"; do
            apply_wallpaper "$output" "$previous_ipc" || true
        done
    fi
}

while IFS= read -r output; do
    changed_outputs+=("$output")
    if ! apply_wallpaper "$output" "$selected_ipc"; then
        restore_wallpaper
        notify-send 'Wallpaper unchanged' "Hyprpaper could not load the image on $output."
        exit 1
    fi
done <<< "$monitors"

if ! mv -fT -- "$pending/selection" "$wallpaper_link"; then
    restore_wallpaper
    notify-send 'Wallpaper unchanged' 'Could not save the selected wallpaper.'
    exit 1
fi

if ! python "$script_dir/wallpaper-palette.py" "$selected"; then
    notify-send 'Wallpaper applied' 'The desktop accent colors could not be updated.'
    exit 0
fi

hyprctl reload >/dev/null 2>&1 || true
dunstctl reload "$config_dir/dunst/zen-hypr.conf" >/dev/null 2>&1 || true

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    while IFS= read -r pid; do
        if grep -Fzxq "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" "/proc/$pid/environ" 2>/dev/null; then
            kill -USR2 "$pid" 2>/dev/null || true
        fi
    done < <(pgrep -u "$(id -u)" -x waybar || true)
fi
