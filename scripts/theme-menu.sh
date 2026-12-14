#!/bin/bash

project_dir=$(cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
wallpaper_dir="$project_dir/wallpapers"
catalog="$project_dir/scripts/wallpapers.tsv"
collection="https://raw.githubusercontent.com/mylinuxforwork/wallpaper/9e9d463d80e6090e1a60cfdfbd17dcd82eddd779"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/chadwm"
state_file="$state_dir/theme"
default_wallpaper="$project_dir/chad.png"

download_wallpapers() {
    local group filename temporary failed=0
    mkdir -p -- "$wallpaper_dir" || return 1
    while IFS=$'\t' read -r group filename; do
        [[ -s "$wallpaper_dir/$filename" ]] && continue
        temporary=$(mktemp "$wallpaper_dir/.download.XXXXXX") || return 1
        if curl -fsSL --connect-timeout 10 --max-time 60 "$collection/$filename" -o "$temporary" &&
            mv -fT -- "$temporary" "$wallpaper_dir/$filename"; then
            printf 'Downloaded %s\n' "$filename"
        else
            rm -f -- "$temporary"
            failed=1
        fi
    done < "$catalog"
    return "$failed"
}

menu() {
    local prompt=$1
    shift
    rofi -dmenu -i -no-custom -p "$prompt" "$@"
}

choose_palette() {
    local path
    for path in "$project_dir"/scripts/bar_themes/*; do
        [[ -f "$path" ]] && printf '%s\n' "${path##*/}"
    done | menu "Desktop colors" -select "$palette"
}

choose_wallpaper() {
    local filter=$1 group filename title choice i selected=0
    local -a paths=() labels=()
    if [[ -z "$filter" ]]; then
        paths+=("$default_wallpaper")
        labels+=("Original ChadWM")
    fi
    while IFS=$'\t' read -r group filename; do
        [[ -z "$filter" || "$group" == "$filter" ]] || continue
        [[ -s "$wallpaper_dir/$filename" ]] || continue
        title=${filename%.*}
        title=${title//[-_]/ }
        paths+=("$wallpaper_dir/$filename")
        labels+=("${title^} · ${group^}")
    done < "$catalog"
    if ((${#paths[@]} == 0)); then
        rofi -e "Choose Download ML4W wallpapers first."
        return 1
    fi

    choice=$(
        for i in "${!paths[@]}"; do
            [[ "${paths[i]}" != "$wallpaper" ]] || selected=$i
        done
        for i in "${!paths[@]}"; do
            printf '%s\0icon\x1f%s\n' "${labels[i]}" "${paths[i]}"
        done | menu "Wallpaper" -show-icons -format i -selected-row "$selected" \
            -theme-str 'window { width: 880px; } listview { columns: 3; lines: 3; fixed-height: false; } element { orientation: vertical; children: [element-icon, element-text]; } element-icon { size: 125px; horizontal-align: 0.5; } element-text { horizontal-align: 0.5; }'
    ) || return 1
    [[ "$choice" =~ ^[0-9]+$ && -v 'paths[choice]' ]] || return 1
    printf '%s\n' "${paths[choice]}"
}

set_wallpaper() {
    feh --no-fehbg --bg-fill -- "$1"
}

save_selection() {
    local temporary
    mkdir -p -- "$state_dir" || return 1
    temporary=$(mktemp "$state_dir/.theme.XXXXXX") || return 1
    if printf '%s\n%s\n' "$palette" "$wallpaper" > "$temporary" &&
        { [[ "$action" == "Change desktop colors" ]] ||
            timeout 5s python3 "$project_dir/scripts/wallpaper-fade.py" "$wallpaper" ||
            set_wallpaper "$wallpaper"; } &&
        mv -fT -- "$temporary" "$state_file"; then
        eww update qs_palette="$palette" >/dev/null 2>&1 || :
        return
    fi
    rm -f -- "$temporary"
    return 1
}

palette=tundra
wallpaper="$default_wallpaper"
if [[ -r "$state_file" ]]; then
    {
        IFS= read -r palette || palette=tundra
        IFS= read -r wallpaper || wallpaper="$default_wallpaper"
    } < "$state_file"
fi
[[ -r "$wallpaper" ]] || wallpaper="$default_wallpaper"

case ${1:-} in
    --restore) set_wallpaper "$wallpaper"; exit $? ;;
    --palette)
        [[ "$palette" =~ ^[a-z0-9_-]+$ && -f "$project_dir/scripts/bar_themes/$palette" ]] || palette=tundra
        printf '%s\n' "$palette"
        exit 0
        ;;
    --download) download_wallpapers; exit $? ;;
    "") ;;
    *) printf 'Usage: %s [--restore|--palette|--download]\n' "$0" >&2; exit 2 ;;
esac

action=$(printf '%s\n' "Match wallpaper and desktop colors" "Change wallpaper" "Change desktop colors" "Download ML4W wallpapers" |
    menu "Desktop theme") || exit 0
case "$action" in
    "Match wallpaper and desktop colors")
        palette=$(choose_palette) || exit 0
        wallpaper=$(choose_wallpaper "$palette") || exit 0
        ;;
    "Change wallpaper")
        wallpaper=$(choose_wallpaper "") || exit 0
        ;;
    "Change desktop colors")
        palette=$(choose_palette) || exit 0
        ;;
    "Download ML4W wallpapers")
        download_wallpapers && exec rofi -e "ML4W wallpapers are ready."
        exec rofi -e "Some wallpapers could not be downloaded. Try again."
        ;;
    *) exit 0 ;;
esac

save_selection || exec rofi -e "ChadWM could not save the selected theme."
