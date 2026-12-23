# Shared helpers for Waybar fuzzel menus (sourced, not run)
# A second click while a menu is open closes it
pkill -x fuzzel && exit 0
fz_sel=""
fuzzel --help 2>&1 | grep -qE -- '--select[= ]' && fz_sel=1
# fz PROMPT PRESELECT  (menu items on stdin)
fz() {
  if [ -n "$fz_sel" ] && [ -n "$2" ]; then
    fuzzel --dmenu --prompt "$1" ${FZ_LINES:+--lines $FZ_LINES} ${FZ_WIDTH:+--width $FZ_WIDTH} --select "$2"
  else
    fuzzel --dmenu --prompt "$1" ${FZ_LINES:+--lines $FZ_LINES} ${FZ_WIDTH:+--width $FZ_WIDTH}
  fi
}
