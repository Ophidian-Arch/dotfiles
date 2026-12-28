#!/usr/bin/env bash
# Ophidian bootstrap: run on the stock Arch ISO.
set -euo pipefail

main() {
    local repo=https://github.com/Ophidian-Arch/dotfiles.git
    local dir=/root/dotfiles

    if [[ $EUID -ne 0 || ! -d /run/archiso ]]; then
        echo "Run this as root on the Arch live ISO." >&2
        exit 1
    fi

    pacman -Sy --noconfirm --needed git
    if [[ -d $dir/.git ]]; then
        git -C "$dir" pull --ff-only
    else
        git clone "$repo" "$dir"
    fi
    exec bash "$dir/install.sh" </dev/tty
}

main "$@"
