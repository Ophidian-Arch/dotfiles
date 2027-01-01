#!/usr/bin/env bash
# Arch Linux + Hyprland automated setup
# Run this from the Arch Live ISO.
set -euo pipefail

# Secure Boot: warn only (the last byte of the variable is 1 when enabled)
SB_VAR=${OPHIDIAN_SB_VAR:-/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c}
if [[ -r $SB_VAR ]] && [[ $(od -An -t u1 "$SB_VAR" | awk "{print \$NF}") == 1 ]]; then
    echo "WARNING: Secure Boot is ON. The installed system will not boot until you turn it off in firmware."
    read -r -p "Press Enter to continue, or Ctrl+C to stop: " </dev/tty
fi

# Use the gum TUI if possible, otherwise the plain prompts
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
USE_TUI=no
if command -v gum >/dev/null || pacman -Sy --noconfirm gum; then
    USE_TUI=yes
    CONFIG=$(mktemp)
    CONFIG="$CONFIG" bash "$SCRIPT_DIR/installer/tui.sh"
    source "$CONFIG"
    rm -f "$CONFIG"
fi

# Prompt for user configuration
[[ $USE_TUI == yes ]] || read -r -p "Enter username: " NEW_USER
[[ $USE_TUI == yes ]] || read -r -p "Enter timezone (e.g., Australia/Sydney): " TIMEZONE
[[ $USE_TUI == yes ]] || read -r -p "Enter locale (e.g., en_AU.UTF-8): " LOCALE
[[ $USE_TUI == yes ]] || read -r -p "Enter hostname (e.g., arch-laptop): " HOSTNAME

# Prompt for a password (hashed immediately; plaintext is never stored)
prompt_password() {
    command -v openssl >/dev/null || { echo "ERROR: openssl not found."; exit 1; }
    local p1 p2
    while true; do
        read -r -s -p "Enter password for $NEW_USER (also used for root): " p1; echo
        read -r -s -p "Confirm password: " p2; echo
        if [[ -z "$p1" ]]; then echo "Password cannot be empty."; continue; fi
        if [[ "$p1" != "$p2" ]]; then echo "Passwords do not match."; continue; fi
        break
    done
    PASS_HASH="$(printf '%s' "$p1" | openssl passwd -6 -stdin)"
    unset p1 p2
}
[[ $USE_TUI == yes ]] || prompt_password

# Validate inputs
if [[ ! "$NEW_USER" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
    echo "ERROR: Invalid username. Must start with a letter or underscore, and contain only lowercase letters, numbers, underscores, or hyphens."
    exit 1
fi
if [[ ! "$HOSTNAME" =~ ^[a-zA-Z0-9-]+$ ]]; then
    echo "ERROR: Invalid hostname. Use only letters, numbers, and hyphens."
    exit 1
fi
if [[ ! -f "/usr/share/zoneinfo/$TIMEZONE" ]]; then
    echo "ERROR: Invalid timezone. Please check /usr/share/zoneinfo."
    exit 1
fi
if ! grep -qxF "$LOCALE UTF-8" /usr/share/i18n/SUPPORTED; then
    echo "ERROR: Invalid locale."
    exit 1
fi

# 1. Detect Boot Mode
if [ -d /sys/firmware/efi/efivars ]; then
    BOOT_MODE="UEFI"
else
    BOOT_MODE="BIOS"
fi
echo "Detected boot mode: $BOOT_MODE"

# 2. Detect CPU Vendor for Microcode
CPU_VENDOR=$(grep -m1 'vendor_id' /proc/cpuinfo | awk '{print $3}')
if [[ "$CPU_VENDOR" == "GenuineIntel" ]]; then
    MICROCODE="intel-ucode"
elif [[ "$CPU_VENDOR" == "AuthenticAMD" ]]; then
    MICROCODE="amd-ucode"
else
    MICROCODE=""
    echo "WARNING: Unknown CPU vendor. Microcode will not be installed."
fi
echo "Detected CPU microcode package: ${MICROCODE:-None}"

# 3. Detect GPU Vendor
# Testing only: OPHIDIAN_FAKE_GPU replaces the lspci result
GPU_INFO=${OPHIDIAN_FAKE_GPU:-$(lspci | grep -i -E "vga|3d|display")}

if grep -qi -E "virtio|virtual|vmware|qxl" <<< "$GPU_INFO"; then
    echo "Detected GPU: Virtual Machine (Virtio)"
    GPU_PKGS="mesa"
elif grep -qiE "\bnvidia\b" <<< "$GPU_INFO"; then
    echo "Detected GPU: NVIDIA"
    source "${SCRIPT_DIR}/installer/nvidia.sh"
    NVIDIA_CLASS=$(nvidia_class "$GPU_INFO")
    echo "NVIDIA driver group: $NVIDIA_CLASS"
    if [[ $NVIDIA_CLASS == open ]]; then
        GPU_PKGS="nvidia-open nvidia-utils nvidia-prime libva-nvidia-driver mesa vulkan-intel"
    else
        GPU_PKGS="mesa vulkan-intel vulkan-nouveau"
        [[ $NVIDIA_CLASS == legacy ]] && GPU_PKGS+=" base-devel git dkms linux-headers linux-lts linux-lts-headers libglvnd egl-wayland egl-wayland2 egl-gbm egl-x11"
    fi
elif grep -qiE "\b(amd|ati)\b" <<< "$GPU_INFO"; then
    echo "Detected GPU: AMD"
    GPU_PKGS="mesa vulkan-radeon"
elif grep -qiE "\bintel\b" <<< "$GPU_INFO"; then
    echo "Detected GPU: Intel"
    GPU_PKGS="mesa vulkan-intel intel-media-driver"
else
    echo "Detected GPU: Unknown (Falling back to basic mesa)"
    GPU_PKGS="mesa"
fi
# Hybrid laptops: also add the Intel video driver next to NVIDIA
if [[ -n ${NVIDIA_CLASS:-} ]] && grep -qiw intel <<< "$GPU_INFO"; then
    GPU_PKGS+=" intel-media-driver"
fi
echo "GPU packages to install: $GPU_PKGS"

# Detect if running in a VM
if [[ "$(systemd-detect-virt)" != "none" ]]; then
    IS_VM="yes"
else
    IS_VM="no"
fi

# Select package tier
[[ $USE_TUI == yes ]] || read -r -p "Package tier, light, standard or full [standard]: " TIER
TIER=${TIER:-standard}
if [[ "$TIER" != "light" && "$TIER" != "standard" && "$TIER" != "full" ]]; then
    echo "Unknown tier: $TIER"
    exit 1
fi

# Optional disk encryption (off by default)
[[ $USE_TUI == yes ]] || read -r -p "Encrypt the disk with LUKS? [y/N]: " LUKS
case "${LUKS,,}" in
    y|yes) LUKS="yes" ;;
    ""|n|no) LUKS="no" ;;
    *) echo "ERROR: answer y or n."; exit 1 ;;
esac

# 4. Select Target Disk
if [[ $USE_TUI != yes ]]; then
    echo "--- Available Disks ---"
    lsblk -dpno NAME,SIZE,MODEL | grep -v -E "sr0|zram|loop"
    echo "-----------------------"
    read -r -p "Enter the target disk (e.g., /dev/nvme0n1 or /dev/vda): " TARGET_DISK
fi

if [[ ! -b "$TARGET_DISK" ]]; then
    echo "ERROR: $TARGET_DISK is not a valid block device."
    exit 1
fi
echo "Selected disk: $TARGET_DISK"

# 5. Partition and Format (WARNING: Destructive!)
if [[ $USE_TUI != yes ]]; then
    read -r -p "WARNING: This will ERASE ALL DATA on $TARGET_DISK. Type the device name ($TARGET_DISK) to continue: " ERASE_CONFIRM
    if [[ "$ERASE_CONFIRM" != "$TARGET_DISK" ]]; then
        echo "Aborting."
        exit 1
    fi
fi

# Ensure formatting tools are installed (Live ISO has them, but just in case)
pacman -Sy --noconfirm --needed dosfstools btrfs-progs arch-install-scripts

# Find the directory where this script is located
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# Full tier: enable multilib on the live ISO so pacstrap can find Steam
if [[ $TIER == full ]]; then
    sed -i '/^#\[multilib\]$/,/^#Include/ s/^#//' /etc/pacman.conf
fi

[[ $IS_VM == yes ]] && GPU_PKGS+=" qemu-guest-agent spice-vdagent"

# Full tier: 32-bit graphics drivers for Steam
if [[ $TIER == full ]]; then
    LIB32="lib32-mesa"
    [[ $GPU_PKGS == *vulkan-radeon* ]] && LIB32+=" lib32-vulkan-radeon"
    [[ $GPU_PKGS == *vulkan-intel* ]] && LIB32+=" lib32-vulkan-intel"
    [[ $GPU_PKGS == *nvidia* ]] && LIB32+=" lib32-nvidia-utils"
    [[ $GPU_PKGS == *vulkan-nouveau* ]] && LIB32+=" lib32-vulkan-nouveau"
    [[ ${NVIDIA_CLASS:-} == legacy ]] && LIB32+=" lib32-libglvnd lib32-zlib lib32-gcc-libs"
    [[ $LIB32 == lib32-mesa ]] && LIB32+=" lib32-vulkan-swrast"
    GPU_PKGS+=" $LIB32"
fi

PKGS=(base linux linux-firmware btrfs-progs networkmanager nano sudo $([[ $LUKS == yes ]] && echo cryptsetup) ${MICROCODE} ${GPU_PKGS} $(cat "${SCRIPT_DIR}/packages-common.txt") $([[ $TIER == light ]] || cat "${SCRIPT_DIR}/packages-standard.txt") $([[ $TIER != full ]] || cat "${SCRIPT_DIR}/packages-full.txt"))
echo "Checking package names..."
pacman -Sy
if ! pacman -Sp "${PKGS[@]}" >/dev/null; then
    echo "ERROR: package check failed. Disk not touched."
    exit 1
fi

if mountpoint -q /mnt; then pkill gpg-agent 2>/dev/null || true; umount -R /mnt 2>/dev/null || true; fi
[[ -e /dev/mapper/cryptroot ]] && cryptsetup close cryptroot
echo "Wiping $TARGET_DISK..."
if [[ "$BOOT_MODE" == "UEFI" ]]; then
    echo "Creating GPT partition table (UEFI)..."
    sfdisk "$TARGET_DISK" <<EOL
label: gpt
size=1G, type=U
type=L
EOL
elif [[ "$BOOT_MODE" == "BIOS" ]]; then
    echo "Creating GPT partition table (BIOS)..."
    sfdisk "$TARGET_DISK" <<EOL
label: gpt
size=1M, type=21686148-6449-6E6F-744E-656564454649
type=L
EOL
fi

udevadm settle

# Handle partition naming for NVMe, loop, and mmcblk devices
if [[ "$TARGET_DISK" =~ [0-9]$ ]]; then
    PART_PREFIX="${TARGET_DISK}p"
else
    PART_PREFIX="${TARGET_DISK}"
fi

# Encrypt root if requested; ROOT_DEV is what gets formatted and mounted
ROOT_PART="${PART_PREFIX}2"
ROOT_DEV="$ROOT_PART"
if [[ "$LUKS" == "yes" ]]; then
    echo "Setting up LUKS on $ROOT_PART..."
    cryptsetup luksFormat "$ROOT_PART"
    cryptsetup open "$ROOT_PART" cryptroot
    ROOT_DEV="/dev/mapper/cryptroot"
fi

echo "Formatting partitions..."
if [[ "$BOOT_MODE" == "UEFI" ]]; then
    mkfs.fat -F 32 "${PART_PREFIX}1"
fi
mkfs.btrfs -f "$ROOT_DEV"

# 6. Create Btrfs Subvolumes and Mount
echo "Creating Btrfs subvolumes..."
mount "$ROOT_DEV" /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
umount /mnt

echo "Mounting system..."
mount -o noatime,compress=zstd,subvol=@ "$ROOT_DEV" /mnt
mkdir -p /mnt/home
mount -o noatime,compress=zstd,subvol=@home "$ROOT_DEV" /mnt/home

if [[ "$BOOT_MODE" == "UEFI" ]]; then
    echo "Mounting EFI partition..."
    mkdir -p /mnt/efi
    mount "${PART_PREFIX}1" /mnt/efi
fi

# 7. Pacstrap (Install base system and packages)
echo "Installing base system and packages (this will take a few minutes)..."

# Install base, kernel, firmware, hardware packages, and common packages from the list
mkdir -p /mnt/etc; echo "KEYMAP=us" > /mnt/etc/vconsole.conf
pacstrap -K /mnt "${PKGS[@]}"

# Full tier: keep multilib enabled on the installed system
if [[ $TIER == full ]]; then
    sed -i '/^#\[multilib\]$/,/^#Include/ s/^#//' /mnt/etc/pacman.conf
fi

# Full tier: ArtCraft launcher (pinned version, checksum verified)
if [[ $TIER == full ]]; then
    AC_VER="0.21.1"
    AC_SUM="36efb7823ae6c45c9dfc897369de69bb204a3b120124e2036b431fa2509ec25e"
    AC_PKG="artcraft-launcher-$AC_VER-linux-x86_64.pkg.tar.zst"
    AC_URL="https://github.com/storytold/craft-launcher/releases/download/v$AC_VER/$AC_PKG"
    if curl -fL -o "/tmp/$AC_PKG" "$AC_URL" &&
        echo "$AC_SUM  /tmp/$AC_PKG" | sha256sum -c &&
        pacstrap -U /mnt "/tmp/$AC_PKG"; then
        echo "ArtCraft launcher installed."
    else
        echo "WARNING: ArtCraft launcher was NOT installed. Continuing."
    fi
fi

# 8. Generate fstab and configure the system inside chroot
echo "Generating fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

echo "Configuring the system inside chroot..."
arch-chroot /mnt /bin/bash <<CHROOT_EOF
set -e
# Set timezone
ln -sf /usr/share/zoneinfo/$TIMEZONE /etc/localtime
hwclock --systohc || echo "WARNING: hwclock failed, continuing"

# Set locale
echo "$LOCALE UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=$LOCALE" > /etc/locale.conf

# Set hostname
echo "$HOSTNAME" > /etc/hostname

# Disable PAM lockout ONLY in VMs (for testing)
if [[ "$IS_VM" == "yes" ]]; then
    echo "deny = 0" > /etc/security/faillock.conf
fi

# Create user (password is set from the host after this block)
useradd -m -G wheel -s /bin/bash $NEW_USER

# Configure sudoers (uncomment wheel group)
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# Enable NetworkManager
systemctl enable NetworkManager bluetooth udisks2 fstrim.timer power-profiles-daemon greetd
systemctl --global enable waybar.service
systemctl enable ufw
sed -i 's/^ENABLED=no/ENABLED=yes/' /etc/ufw/ufw.conf
CHROOT_EOF

# Set passwords from the host (hash arrives via stdin; never in a heredoc or on a command line)
printf 'root:%s\n%s:%s\n' "$PASS_HASH" "$NEW_USER" "$PASS_HASH" | arch-chroot /mnt chpasswd -e

# LUKS: teach the initramfs to unlock root, then rebuild it
if [[ "$LUKS" == "yes" ]]; then
    sed -i -E '/^HOOKS=/{s/ keyboard / /; s/ autodetect / keyboard autodetect /; s/ filesystems / sd-encrypt filesystems /}' /mnt/etc/mkinitcpio.conf
    grep -q '^HOOKS=.* sd-encrypt filesystems ' /mnt/etc/mkinitcpio.conf
    arch-chroot /mnt mkinitcpio -P
fi

# Hardware hook: match on the ISO side, stage the script for the chroot
HW_SCRIPT=$(bash "$SCRIPT_DIR/hardware/match.sh")
if [[ -n "$HW_SCRIPT" ]]; then
    echo "Hardware script for this machine: $HW_SCRIPT"
    install -m 755 "$SCRIPT_DIR/hardware/$HW_SCRIPT" /mnt/root/hw-hook.sh
fi

# LUKS: GRUB settings, needed before grub-install runs
if [[ "$LUKS" == "yes" ]]; then
    arch-chroot /mnt pacman -S --noconfirm grub
    LUKS_UUID=$(blkid -s UUID -o value "$ROOT_PART")
    sed -i 's/^#GRUB_ENABLE_CRYPTODISK=y/GRUB_ENABLE_CRYPTODISK=y/' /mnt/etc/default/grub
    sed -i "s/^GRUB_CMDLINE_LINUX=\"/&rd.luks.name=$LUKS_UUID=cryptroot /" /mnt/etc/default/grub
    grep -q '^GRUB_ENABLE_CRYPTODISK=y' /mnt/etc/default/grub
    grep -q "^GRUB_CMDLINE_LINUX=\"rd.luks.name=$LUKS_UUID=cryptroot " /mnt/etc/default/grub
fi

# 9. Install and Configure Bootloader (GRUB + grub-btrfs)
echo "Installing bootloader and configuring GRUB..."
arch-chroot /mnt /bin/bash <<CHROOT_EOF
set -e
pacman -S --noconfirm grub grub-btrfs

if [[ "$BOOT_MODE" == "UEFI" ]]; then
    pacman -S --noconfirm efibootmgr
    grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=GRUB --removable --modules="btrfs"
else
    grub-install --target=i386-pc --modules="btrfs" "$TARGET_DISK"
fi

# Generate the main GRUB config
# Hardware hook: run the staged script, stop the install if it fails
if [[ -f /root/hw-hook.sh ]]; then
    bash /root/hw-hook.sh || { echo "ERROR: hardware hook failed, stopping."; exit 1; }
    rm /root/hw-hook.sh
fi
echo 'GRUB_TOP_LEVEL="/boot/vmlinuz-linux"' >> /etc/default/grub
grub-mkconfig -o /boot/grub/grub.cfg

# Configure grub-btrfsd to watch Timeshift instead of Snapper
mkdir -p /etc/systemd/system/grub-btrfsd.service.d
cat << 'SERVICE_EOF' > /etc/systemd/system/grub-btrfsd.service.d/override.conf
[Service]
ExecStart=
ExecStart=/usr/bin/grub-btrfsd --syslog --timeshift-auto
SERVICE_EOF

# Enable the service
systemctl enable grub-btrfsd
CHROOT_EOF

# 10. Deploy Dotfiles, Configure ZRAM, and Create Symlinks
echo "Deploying dotfiles and configuring ZRAM..."

# Configure ZRAM
echo "[zram0]" > /mnt/etc/systemd/zram-generator.conf
echo "zram-size = ram / 2" >> /mnt/etc/systemd/zram-generator.conf
echo "swap-priority = 100" >> /mnt/etc/systemd/zram-generator.conf
echo "fs-type = swap" >> /mnt/etc/systemd/zram-generator.conf

# Copy the dotfiles repo into the new user's home directory
cp -R "$SCRIPT_DIR" "/mnt/home/$NEW_USER/dotfiles"

# Enter chroot to fix ownership and create symlinks
arch-chroot /mnt /bin/bash <<CHROOT_EOF
set -e
chown -R $NEW_USER:$NEW_USER /home/$NEW_USER/dotfiles

# System-level symlink for Greetd
mkdir -p /etc/greetd
cp /home/$NEW_USER/dotfiles/config/greetd/config.toml /etc/greetd/config.toml
chown root:root /etc/greetd/config.toml
chmod 644 /etc/greetd/config.toml

# System-level links for the dots scripts
ln -sfn /home/$NEW_USER/dotfiles/bin/dots-{pull,push,upgrade,nvidia-rebuild} /usr/local/bin/

# User-level symlinks
runuser -u $NEW_USER -- bash -ec '
  mkdir -p ~/.config
  ln -sfn ~/dotfiles/config/hypr ~/.config/hypr
  ln -sfn ~/dotfiles/config/waybar ~/.config/waybar
  ln -sfn ~/dotfiles/config/mako ~/.config/mako
  ln -sfn ~/dotfiles/config/fuzzel ~/.config/fuzzel
  ln -sfn ~/dotfiles/config/kitty ~/.config/kitty
  ln -sfn ~/dotfiles/config/gtk-3.0 ~/.config/gtk-3.0
  ln -sfn ~/dotfiles/config/gtk-4.0 ~/.config/gtk-4.0
  ln -sfn ~/dotfiles/config/qt6ct ~/.config/qt6ct
  ln -sfn ~/dotfiles/config/xkb ~/.config/xkb
  mkdir -p ~/.local/share/applications
  ln -sf ~/dotfiles/local/share/applications/keybinds.desktop ~/.local/share/applications/keybinds.desktop
  mkdir -p ~/dotfiles/wallpapers
  [ -e ~/dotfiles/wallpapers/wall.png ] || cp ~/dotfiles/assets/default-wall.png ~/dotfiles/wallpapers/wall.png || echo "WARNING: wallpaper copy failed, continuing"
  ~/dotfiles/config/hypr/scripts/theme-apply green || echo "WARNING: theme setup failed, continuing"
  ln -sf ~/dotfiles/local/share/applications/theme.desktop ~/dotfiles/local/share/applications/wallpaper.desktop ~/.local/share/applications/
  mkdir -p ~/.config/Thunar
  [ -e ~/.config/Thunar/uca.xml ] || cp ~/dotfiles/config/thunar/uca.xml ~/.config/Thunar/ || echo "WARNING: thunar actions copy failed, continuing"
  if [ ! -e ~/.config/fcitx5/profile ]; then
    mkdir -p ~/.config/fcitx5 &&
    cp ~/dotfiles/config/fcitx5/profile ~/.config/fcitx5/ ||
    echo "WARNING: fcitx5 profile copy failed, continuing"
  fi
  if [ ! -e ~/.config/mozilla/firefox/profiles.ini ]; then
    mkdir -p ~/.config/mozilla/firefox/ophidian.default/chrome &&
    cp ~/dotfiles/config/firefox/user.js ~/.config/mozilla/firefox/ophidian.default/ &&
    ln -sfn ~/dotfiles/config/firefox/userChrome.css ~/.config/mozilla/firefox/ophidian.default/chrome/userChrome.css &&
    cp ~/dotfiles/config/firefox/profiles.ini ~/.config/mozilla/firefox/ ||
    echo "WARNING: firefox theme setup failed, continuing"
  fi
'

# Set dark theme for GTK apps (requires dbus in chroot)
runuser -u $NEW_USER -- dbus-run-session -- env XDG_RUNTIME_DIR=/tmp gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' || echo "WARNING: gsettings failed, continuing"
runuser -u $NEW_USER -- dbus-run-session -- env XDG_RUNTIME_DIR=/tmp gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || echo "WARNING: gsettings failed, continuing"
runuser -u $NEW_USER -- dbus-run-session -- env XDG_RUNTIME_DIR=/tmp gsettings set org.gnome.desktop.interface icon-theme 'Ophidian-green' || echo "WARNING: gsettings failed, continuing"
CHROOT_EOF


# 11. Make Mousepad the default editor for plain text and empty files
cat > "/mnt/home/$NEW_USER/.config/mimeapps.list" <<'MIME_EOF'
[Default Applications]
text/plain=org.xfce.mousepad.desktop
application/x-zerosize=org.xfce.mousepad.desktop
image/jpeg=org.xfce.ristretto.desktop
image/png=org.xfce.ristretto.desktop
image/webp=org.xfce.ristretto.desktop
image/gif=org.xfce.ristretto.desktop
image/bmp=org.xfce.ristretto.desktop
image/tiff=org.xfce.ristretto.desktop
image/svg+xml=org.xfce.ristretto.desktop
MIME_EOF
arch-chroot /mnt chown "$NEW_USER:$NEW_USER" "/home/$NEW_USER/.config/mimeapps.list"

# Thunar's Xfce wallpaper plugin does nothing on Hyprland
sed -i '/^\[options\]/a NoExtract = usr/lib/thunarx-3/thunar-wallpaper-plugin.so' /mnt/etc/pacman.conf
rm -f /mnt/usr/lib/thunarx-3/thunar-wallpaper-plugin.so

# Legacy NVIDIA cards: AUR build, falls back to nouveau on failure
if [[ ${NVIDIA_CLASS:-} == legacy ]]; then
    arch-chroot /mnt bash "/home/$NEW_USER/dotfiles/installer/nvidia-legacy.sh" "$NEW_USER" ||
        echo "WARNING: NVIDIA step failed."
fi
