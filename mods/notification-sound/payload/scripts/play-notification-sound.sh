#!/usr/bin/env bash
set -euo pipefail

preset="${1:-kde-theme}"
custom_path="${2:-}"
urgent="${3:-0}"

play_file() {
    local f="$1"
    [[ -f "$f" ]] || return 1
    if command -v pw-play >/dev/null 2>&1; then
        exec pw-play "$f" >/dev/null 2>&1
    elif command -v paplay >/dev/null 2>&1; then
        exec paplay "$f" >/dev/null 2>&1
    fi
    return 1
}

read_kde_theme() {
    local kdeglobals="${XDG_CONFIG_HOME:-$HOME/.config}/kdeglobals"
    [[ -f "$kdeglobals" ]] || return 1
    awk '
        /^\[Sounds\]/ { in_sec=1; next }
        /^\[/ { in_sec=0 }
        in_sec && /^Theme=/ { sub(/^Theme=/, ""); gsub(/\r/, ""); print; exit }
    ' "$kdeglobals"
}

read_gtk_theme() {
    local ini="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/settings.ini"
    [[ -f "$ini" ]] || return 1
    awk -F= '/^gtk-sound-theme-name=/ { gsub(/\r/, "", $2); print $2; exit }' "$ini"
}

find_theme_dir() {
    local t="$1"
    local base
    for base in "${XDG_DATA_HOME:-$HOME/.local/share}/sounds" "/usr/local/share/sounds" "/usr/share/sounds"; do
        if [[ -d "$base/$t" ]]; then
            printf '%s\n' "$base/$t"
            return 0
        fi
    done
    return 1
}

find_sound_in_dir() {
    local dir="$1"
    shift
    local name ext sub
    for name in "$@"; do
        for sub in "stereo" ""; do
            for ext in oga ogg wav mp3 opus flac; do
                local candidate="${dir}${sub:+/$sub}/$name.$ext"
                if [[ -f "$candidate" ]]; then
                    printf '%s\n' "$candidate"
                    return 0
                fi
            done
        done
    done
    return 1
}

case "$preset" in
    custom)
        custom_path="${custom_path/#\~/$HOME}"
        if [[ -n "$custom_path" ]] && play_file "$custom_path"; then
            exit 0
        fi
        if [[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/ambxst/notification-sound" ]]; then
            play_file "${XDG_CONFIG_HOME:-$HOME/.config}/ambxst/notification-sound" && exit 0
        fi
        ;;
    ocean-message)
        play_file "/usr/share/sounds/ocean/stereo/message-new-instant.oga" && exit 0
        ;;
    ocean-complete)
        play_file "/usr/share/sounds/ocean/stereo/outcome-success.oga" && exit 0
        ;;
    ocean-bell)
        play_file "/usr/share/sounds/ocean/stereo/bell.oga" && exit 0
        ;;
    freedesktop-message)
        play_file "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga" && exit 0
        ;;
    freedesktop-complete)
        play_file "/usr/share/sounds/freedesktop/stereo/complete.oga" && exit 0
        ;;
    freedesktop-bell)
        play_file "/usr/share/sounds/freedesktop/stereo/bell.oga" && exit 0
        ;;
esac

# Default / "kde-theme": resolve active XDG / KDE sound theme
theme="$(read_kde_theme || true)"
if [[ -z "$theme" ]]; then
    theme="$(read_gtk_theme || true)"
fi
theme="${theme:-freedesktop}"

if [[ "$urgent" == "1" ]]; then
    names=(dialog-warning complete outcome-success message-attention message-new-instant bell)
else
    names=(message-new-instant message dialog-information complete outcome-success bell)
fi

visited="|"
queue=("$theme")
hop=0
while (( ${#queue[@]} > 0 && hop < 6 )); do
    cur="${queue[0]}"
    queue=("${queue[@]:1}")
    [[ "$visited" == *"|$cur|"* ]] && continue
    visited="${visited}${cur}|"

    if tdir="$(find_theme_dir "$cur")"; then
        if found="$(find_sound_in_dir "$tdir" "${names[@]}")"; then
            play_file "$found" && exit 0
        fi
        if [[ -f "$tdir/index.theme" ]]; then
            inherits="$(awk -F= '/^Inherits=/ { gsub(/\r/, "", $2); print $2; exit }' "$tdir/index.theme")"
            IFS=',' read -ra parents <<< "$inherits"
            for p in "${parents[@]}"; do
                p="${p#"${p%%[![:space:]]*}"}"
                p="${p%"${p##*[![:space:]]}"}"
                [[ -n "$p" ]] && queue+=("$p")
            done
        fi
    fi
    ((hop++)) || true
done

if command -v canberra-gtk-play >/dev/null 2>&1; then
    exec canberra-gtk-play --id=message-new-instant >/dev/null 2>&1
fi
play_file "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga" || true
