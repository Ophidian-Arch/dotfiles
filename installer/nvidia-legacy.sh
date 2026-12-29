# Build the 580xx driver (AUR). Run as root: nvidia-legacy.sh USERNAME
# Never fails the install: on error it rolls back to nouveau.
user=$1
if ! pacman -Qq linux-lts &>/dev/null ||
    { [[ -z ${OPHIDIAN_FAKE_GPU:-} ]] &&
      ! grep -qs 0x10de /sys/bus/pci/devices/*/vendor; }; then
    echo "Not a legacy NVIDIA install. Nothing done."
    exit 1
fi
dir=$(mktemp -d /var/tmp/nvidia.XXXXXX) || exit 0
chown "$user": "$dir"

has_module() {
    local p
    for p in /usr/lib/modules/*/pkgbase; do
        find "${p%/pkgbase}" -name 'nvidia.ko*' | grep -q . || return 1
    done
}

build() {
    runuser -u "$user" -- env HOME="$dir" bash -c '
        cd "$HOME" &&
        git clone https://aur.archlinux.org/nvidia-580xx-utils.git src &&
        git -C src checkout -q 444a1747c95f22195d5932f9a7515cfbe3e84671 &&
        cd src && makepkg' &&
    pacman -U --noconfirm "$dir"/src/nvidia-580xx-{utils,dkms}-[0-9]*.pkg.tar.zst &&
    has_module
}

build32() {
    runuser -u "$user" -- env HOME="$dir" bash -c '
        cd "$HOME" &&
        git clone https://aur.archlinux.org/lib32-nvidia-580xx-utils.git src32 &&
        git -C src32 checkout -q ba5d41b7a2b123ba2ad516b8c82f75028c640d8c &&
        cd src32 && makepkg' || return 1
    local ver
    ver=$(pacman -Q nvidia-580xx-utils | awk '{print $2}')
    pacman -U --noconfirm "$dir"/src32/lib32-nvidia-580xx-utils-"${ver%-*}"-*.pkg.tar.zst
}

if build; then
    echo "NVIDIA 580xx installed."
    if pacman -Qq lib32-mesa &>/dev/null; then
        build32 || echo "WARNING: 32-bit NVIDIA failed. 32-bit games may not work."
    fi
elif [[ ${2:-} == rebuild ]]; then
    echo "WARNING: NVIDIA rebuild failed. Nothing was removed."
    echo "Check 'dkms status' before rebooting."
else
    echo "WARNING: NVIDIA build failed. Using nouveau."
    for p in lib32-nvidia-580xx-utils nvidia-580xx-dkms nvidia-580xx-utils; do
        pacman -Qq "$p" &>/dev/null && pacman -R --noconfirm "$p"
    done
    mkinitcpio -P
fi
rm -rf "$dir"
exit 0
