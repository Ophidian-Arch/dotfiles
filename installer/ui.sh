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

list_disks() {
    lsblk -dpno NAME,TYPE,SIZE,MODEL |
        awk '$2 == "disk" && $1 !~ /zram|loop|boot[0-9]/ { $2=""; print }'
}

safe_disks() {
    local disk rest
    list_disks | while read -r disk rest; do
        [[ $(lsblk -no FSTYPE "$disk") == *iso9660* ]] || echo "$disk $rest"
    done
}

pick_disk() {
    local disks choice
    mapfile -t disks < <(safe_disks)
    ((${#disks[@]})) || return 1
    header >&2
    choice=$(menu "Target disk (will be erased)" "${disks[@]}") || return 1
    echo "${choice%% *}"
}

confirm_disk() {
    local disk=$1 info answer
    info=$(safe_disks | grep "^$disk ") || return 1
    header >&2
    centred --foreground "#ff3131" --margin "0 0 1 0" \
        "ALL DATA will be erased on:" "$info" >&2
    answer=$(menu "Erase this disk?" "No, go back" "Yes, erase it") || return 1
    [[ $answer == "Yes, erase it" ]] || return 1
    header >&2
    centred --foreground "#ff3131" --margin "0 0 1 0" \
        "Last check:" "$info" >&2
    answer=$(gum input --no-show-help --header "Type YES to erase" \
        --padding "0 $(( ($(tput cols) - 30) / 2 ))" --width 30 \
        --cursor.foreground "$ACCENT" --header.foreground "$TEXT") || return 1
    [[ $answer == YES ]]
}

pick_tz() {
    local guess choice
    guess=$(curl -fs --max-time 5 https://ipapi.co/timezone) || guess=""
    header >&2
    if [[ -n $guess ]] && valid_tz "$guess"; then
        choice=$(menu "Timezone" "$guess" "Choose from list") || return 1
        if [[ $choice == "$guess" ]]; then echo "$guess"; return; fi
    fi
    timedatectl list-timezones |
        gum filter --no-show-help --header "Search timezone" --height 10 \
            --padding "0 $(( ($(tput cols) - 30) / 2 ))" \
            --indicator.foreground "$ACCENT" --header.foreground "$TEXT"
}

pick_locale() {
    local choice
    header >&2
    choice=$(menu "Choose your language" "English (Australia)" \
        "English (US)" "English (UK)" "Other (search)") || return 1
    case $choice in
        "English (Australia)") echo en_AU.UTF-8 ;;
        "English (US)") echo en_US.UTF-8 ;;
        "English (UK)") echo en_GB.UTF-8 ;;
        *) list_locales |
            gum filter --no-show-help --header "Search language" --height 10 \
                --padding "0 $(( ($(tput cols) - 30) / 2 ))" \
                --indicator.foreground "$ACCENT" --header.foreground "$TEXT" | awk '{ print $NF }' ;;
    esac
}

list_locales() {
    awk '$2 == "UTF-8" {
        code = $1; file = code; sub(/\.UTF-8/, "", file)
        path = "/usr/share/i18n/locales/" file
        lang = ""; terr = ""
        while ((getline line < path) > 0) {
            split(line, q, "\"")
            if (line ~ /^language /) lang = q[2]
            if (line ~ /^territory /) terr = q[2]
        }
        close(path)
        if (terr != "")
            lang = lang " (" toupper(substr(terr, 1, 1)) substr(terr, 2) ")"
        print lang "  " code
    }' /usr/share/i18n/SUPPORTED
}
