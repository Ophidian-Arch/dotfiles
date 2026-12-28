# Build the 580xx driver (AUR). Run as root: nvidia-legacy.sh USERNAME
# Never fails the install: on error it rolls back to nouveau.
user=$1
dir=$(mktemp -d /var/tmp/nvidia.XXXXXX) || exit 0
chown "$user": "$dir"

has_module() {
    find /usr/lib/modules -name 'nvidia.ko*' | grep -q .
}

build() {
    runuser -u "$user" -- env HOME="$dir" bash -c '
        cd "$HOME" &&
        git clone https://aur.archlinux.org/nvidia-580xx-utils.git src &&
        cd src && makepkg' &&
    pacman -U --noconfirm "$dir"/src/nvidia-580xx-{utils,dkms}-[0-9]*.pkg.tar.zst &&
    has_module
}

if build; then
    echo "NVIDIA 580xx installed."
else
    echo "WARNING: NVIDIA build failed. Using nouveau."
    for p in nvidia-580xx-dkms nvidia-580xx-utils; do
        pacman -Qq "$p" &>/dev/null && pacman -R --noconfirm "$p"
    done
    mkinitcpio -P
fi
rm -rf "$dir"
exit 0
