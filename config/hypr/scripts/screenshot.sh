#!/bin/bash
# Always copy the screenshot; save a file only if chosen in Satty.

CHOICE=$(printf 'Region\nWindow\nFull Screen' | fuzzel --dmenu --prompt "Screenshot: " --lines 3)
mkdir -p ~/Pictures
FILE_NAME=~/Pictures/screenshot_$(date +%Y%m%d_%H%M%S).png
sleep 0.2  # let the screen repaint after the menu closes

shoot() {  # arguments are passed to grim
    local tmp
    tmp=$(mktemp --suffix=.png) || return 1
    if grim "$@" "$tmp"; then
        wl-copy --type image/png < "$tmp"
        GSK_RENDERER=gl satty --copy-command wl-copy -f "$tmp" -o "$FILE_NAME"
    fi
    rm -f "$tmp"
}

case $CHOICE in
    "Region")
        GEOM=$(slurp) && shoot -g "$GEOM" ;;
    "Window")
        GEOM=$(hyprctl activewindow -j | jq -r 'if .at then "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" else "none" end')
        if [ "$GEOM" != "none" ]; then shoot -g "$GEOM"
        else notify-send "Screenshot Error" "No active window found."; fi ;;
    "Full Screen")
        shoot ;;
esac
