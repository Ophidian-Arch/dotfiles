#!/usr/bin/env bash
# Asks the questions and writes the config. Touches no disk.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/ui.sh"
CONFIG=${CONFIG:-/tmp/install.conf}

NEW_USER=$(ask "Username" valid_user) || exit 1
HOSTNAME=$(ask "Computer name (hostname), no spaces" valid_host) || exit 1
TIMEZONE=$(pick_tz) || exit 1
LOCALE=$(pick_locale) || exit 1
PASS_HASH=$(ask_pass) || exit 1
header
TIER=$(menu "Package tier" --selected="Standard  for everyday use" \
    "Light     for older computers" \
    "Standard  for everyday use" \
    "Full      for gaming and creating") || exit 1
TIER=${TIER%% *}
TIER=${TIER,,}
header
LUKS=$(menu "Encrypt with LUKS?" no yes) || exit 1
while true; do
    TARGET_DISK=$(pick_disk) || exit 1
    if confirm_disk "$TARGET_DISK"; then break; fi
done

rm -f "$CONFIG"
(umask 077
 for v in NEW_USER HOSTNAME TIMEZONE LOCALE PASS_HASH TIER LUKS TARGET_DISK; do
     printf '%s=%q\n' "$v" "${!v}"
 done > "$CONFIG")
header
centred "Saved to $CONFIG"
