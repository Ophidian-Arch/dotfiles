ACCENT="#39ff14" TEXT="#d8dae5" MUTED="#6c7086"
SUBTITLE="H Y P R L A N D   I N S T A L L E R"
BANNER="$(dirname "${BASH_SOURCE[0]}")/../assets/banner.txt"

centred() { gum style --width "$(tput cols)" --align center "$@"; }

header() {
    clear
    centred --foreground "$ACCENT" --margin "2 0 0 0" "$(cat "$BANNER")"
    centred --foreground "$MUTED" --margin "1 0 2 0" \
        "$SUBTITLE"
}

menu() {
    local title=$1; shift
    centred --foreground "$MUTED" --margin "0 0 1 0" \
        'up/down: move   enter: select   esc: cancel' >&2
    gum choose --no-show-help --header "$title" \
        --padding "0 $(( ($(tput cols) - ${#title}) / 2 ))" \
        --cursor "> " --cursor.foreground "$ACCENT" \
        --header.foreground "$TEXT" "$@"
}

valid_user() { [[ $1 =~ ^[a-z_][a-z0-9_-]*$ ]]; }

ask() {
    local title=$1 check=$2 value note=""
    while true; do
        header >&2
        centred --foreground "#ff3131" --margin "0 0 1 0" "$note" >&2
        value=$(gum input --no-show-help --header "$title" \
            --padding "0 $(( ($(tput cols) - 30) / 2 ))" --width 30 \
            --cursor.foreground "$ACCENT" \
            --header.foreground "$TEXT") || return 1
        if "$check" "$value"; then printf '%s\n' "$value"; return 0; fi
        note="Not valid, try again."
    done
}

pass_box() {
    gum input --password --no-show-help --header "$1" \
        --padding "0 $(( ($(tput cols) - 30) / 2 ))" --width 30 \
        --cursor.foreground "$ACCENT" --header.foreground "$TEXT"
}

ask_pass() {
    local p1 p2 note=""
    while true; do
        header >&2
        centred --foreground "#ff3131" --margin "0 0 1 0" "$note" >&2
        p1=$(pass_box "Password (also for root)") || return 1
        p2=$(pass_box "Confirm password") || return 1
        if [[ -z $p1 ]]; then note="Password cannot be empty."
        elif [[ $p1 != "$p2" ]]; then note="Passwords do not match."
        else printf '%s' "$p1" | openssl passwd -6 -stdin; return
        fi
    done
}

valid_host() { [[ $1 =~ ^[a-zA-Z0-9-]+$ ]]; }
valid_tz() { [[ -f /usr/share/zoneinfo/$1 ]]; }
valid_locale() { grep -qxF "$1 UTF-8" /usr/share/i18n/SUPPORTED; }
