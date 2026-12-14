#!/bin/bash

# Options for the fuzzel menu
OPTIONS="Region\nWindow\nFull Screen"

# Show the menu and store the choice
CHOICE=$(echo -e "$OPTIONS" | fuzzel --dmenu --prompt "Screenshot: ")

# Ensure a Pictures folder exists
mkdir -p ~/Pictures
FILE_NAME=~/Pictures/screenshot_$(date +%Y%m%d_%H%M%S).png

# Give the VM a tiny moment to repaint after the menu closes
sleep 0.2

case $CHOICE in
    "Region")
        if grim -g "$(slurp)" - | GSK_RENDERER=gl satty --copy-command wl-copy --save-after-copy -f - -o "$FILE_NAME"; then
            exit 0
        fi
        ;;
    "Window")
        # Get the exact coordinates and size of the active window using jq
        GEOM=$(hyprctl activewindow -j | jq -r 'if .at then "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" else "none" end')
        if [ "$GEOM" != "none" ]; then
            grim -g "$GEOM" - | GSK_RENDERER=gl satty --copy-command wl-copy --save-after-copy -f - -o "$FILE_NAME"
        else
            notify-send "Screenshot Error" "No active window found." 
        fi
        ;;
    "Full Screen")
        grim - | GSK_RENDERER=gl satty --copy-command wl-copy --save-after-copy -f - -o "$FILE_NAME"
        ;;
esac
