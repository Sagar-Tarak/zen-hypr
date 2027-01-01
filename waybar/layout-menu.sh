#!/usr/bin/env bash
set -euo pipefail

repo_config="$(dirname "$(realpath "${BASH_SOURCE[0]}")")/config.jsonc"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/zen-hypr/waybar"
active_config="$state_dir/config.json"
profile_ids=(wide centered sumi-ink warm-stone)
profile_labels=('Floating Wide' 'Centered · 480 px' 'Sumi Ink · 440 px' 'Warm Stone · Edge to edge')

write_layout() {
    local profile=$1 pending
    mkdir -p "$state_dir"
    pending=$(mktemp "$state_dir/config.XXXXXX")
    if ! jq -n --arg base "$repo_config" --arg profile "$profile" '
        {include: $base, name: $profile}
        + if $profile == "centered" then
            {width: 480, "margin-left": 0, "margin-right": 0}
          elif $profile == "sumi-ink" then
            {width: 440, height: 30, "margin-left": 0, "margin-right": 0}
          elif $profile == "warm-stone" then
            {height: 30, "margin-top": 0, "margin-left": 0, "margin-right": 0, "margin-bottom": 0}
          else {} end
    ' > "$pending" || ! mv -fT "$pending" "$active_config"; then
        rm -f -- "$pending"
        return 1
    fi
}

current_profile=wide
if [[ -r "$active_config" ]]; then
    current_profile=$(jq -r '
        if .name == "sumi-ink" or .name == "warm-stone" then .name
        elif .name == "centered" or .width == 520 or .width == 480 then "centered"
        else "wide" end
    ' "$active_config") || current_profile=wide
fi

case "${1:-pick}" in
    prepare)
        write_layout "$current_profile"
        printf '%s\n' "$active_config"
        exit
        ;;
    pick) ;;
    *) printf 'Usage: %s [prepare|pick]\n' "$0" >&2; exit 2 ;;
esac

selected_row=0
for row in "${!profile_ids[@]}"; do
    if [[ "${profile_ids[row]}" == "$current_profile" ]]; then
        selected_row=$row
        break
    fi
done

if ! choice=$(printf '%s\n' "${profile_labels[@]}" | rofi -dmenu -i -no-custom -format i \
    -selected-row "$selected_row" -config "$config_dir/rofi/hypr.rasi" \
    -theme-str 'window { width: 420px; } entry { placeholder: "外観"; } listview { lines: 4; } element { children: [element-text]; }'); then
    exit 0
fi

case "$choice" in
    0|1|2|3) write_layout "${profile_ids[choice]}" ;;
    *) exit 0 ;;
esac

reloaded=false
while IFS= read -r pid; do
    # Other Wayland sessions can run a separate Waybar under the same user.
    if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] &&
        grep -Fzxq "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" "/proc/$pid/environ" 2>/dev/null &&
        kill -USR2 "$pid" 2>/dev/null; then
        reloaded=true
    fi
done < <(pgrep -u "$(id -u)" -x waybar || true)

if [[ "$reloaded" == false ]]; then
    exec waybar
fi
