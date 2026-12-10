#!/usr/bin/env bash
# Arch Linux + Hyprland automated setup
# Run this from the Arch Live ISO.
set -euo pipefail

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
GPU_INFO=$(lspci | grep -i -E "vga|3d|display")

if echo "$GPU_INFO" | grep -qi -E "virtio|virtual|vmware|qxl"; then
    echo "Detected GPU: Virtual Machine (Virtio)"
    GPU_PKGS="mesa"
elif echo "$GPU_INFO" | grep -qiE "\bnvidia\b"; then
    echo "Detected GPU: NVIDIA"
    GPU_PKGS="nvidia nvidia-utils mesa"
elif echo "$GPU_INFO" | grep -qiE "\b(amd|ati)\b"; then
    echo "Detected GPU: AMD"
    GPU_PKGS="mesa vulkan-radeon libva-mesa-driver"
elif echo "$GPU_INFO" | grep -qiE "\bintel\b"; then
    echo "Detected GPU: Intel"
    GPU_PKGS="mesa vulkan-intel intel-media-driver"
else
    echo "Detected GPU: Unknown (Falling back to basic mesa)"
    GPU_PKGS="mesa"
fi
echo "GPU packages to install: $GPU_PKGS"

# 4. Select Target Disk
echo "--- Available Disks ---"
lsblk -dpno NAME,SIZE,MODEL | grep -v -E "sr0|zram|loop"
echo "-----------------------"
read -p "Enter the target disk (e.g., /dev/nvme0n1 or /dev/vda): " TARGET_DISK

if [[ ! -b "$TARGET_DISK" ]]; then
    echo "ERROR: $TARGET_DISK is not a valid block device."
    exit 1
fi
echo "Selected disk: $TARGET_DISK"

# 5. Partition and Format (WARNING: Destructive!)
read -p "WARNING: This will ERASE ALL DATA on $TARGET_DISK. Type YES to continue: " ERASE_CONFIRM
if [[ "$ERASE_CONFIRM" != "YES" ]]; then
    echo "Aborting."
    exit 1
fi

# Ensure formatting tools are installed (Live ISO has them, but just in case)
pacman -Sy --noconfirm dosfstools btrfs-progs arch-install-scripts

if mountpoint -q /mnt; then fuser -km /mnt 2>/dev/null || true; umount -R /mnt 2>/dev/null || true; fi
echo "Wiping $TARGET_DISK..."
wipefs -af "$TARGET_DISK"

if [[ "$BOOT_MODE" == "UEFI" ]]; then
    echo "Creating GPT partition table (UEFI)..."
    sfdisk "$TARGET_DISK" <<EOL
label: gpt
size=1G, type=U
type=L
EOL

    # Handle partition naming for NVMe and loop devices
    if [[ "$TARGET_DISK" == *"nvme"* || "$TARGET_DISK" == *"loop"* ]]; then
        PART_PREFIX="${TARGET_DISK}p"
    else
        PART_PREFIX="${TARGET_DISK}"
    fi

    echo "Formatting partitions..."
    mkfs.fat -F 32 "${PART_PREFIX}1"
    mkfs.btrfs -f "${PART_PREFIX}2"
else
    echo "ERROR: BIOS mode is not yet supported in this script."
    exit 1
fi

# 6. Create Btrfs Subvolumes and Mount
echo "Creating Btrfs subvolumes..."
mount "${PART_PREFIX}2" /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
umount /mnt

echo "Mounting system..."
mount -o noatime,compress=zstd,subvol=@ "${PART_PREFIX}2" /mnt
mkdir -p /mnt/home
mount -o noatime,compress=zstd,subvol=@home "${PART_PREFIX}2" /mnt/home

echo "Mounting EFI partition..."
mkdir -p /mnt/efi
mount "${PART_PREFIX}1" /mnt/efi

# 7. Pacstrap (Install base system and packages)
echo "Installing base system and packages (this will take a few minutes)..."
# Find the directory where this script is located
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# Install base, kernel, firmware, hardware packages, and common packages from the list
pacstrap -K /mnt base linux linux-firmware btrfs-progs networkmanager nano sudo ${MICROCODE} ${GPU_PKGS} $(cat "${SCRIPT_DIR}/packages-common.txt")

# 8. Generate fstab and configure the system inside chroot
echo "Generating fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

echo "Configuring the system inside chroot..."
arch-chroot /mnt /bin/bash <<'CHROOT_EOF'
# Set timezone
ln -sf /usr/share/zoneinfo/Australia/Sydney /etc/localtime
hwclock --systohc

# Set locale
echo "en_AU.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_AU.UTF-8" > /etc/locale.conf

# Set hostname
echo "arch-hypr" > /etc/hostname

# Set root password (default to 'root' for the automated script)
echo "root:root" | chpasswd

# Create user and set password
useradd -m -G wheel -s /bin/bash Ophidian
echo "Ophidian:Ophidian" | chpasswd

# Configure sudoers (uncomment wheel group)
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# Enable NetworkManager
systemctl enable NetworkManager bluetooth udisks2 fstrim.timer power-profiles-daemon greetd
CHROOT_EOF

# 9. Install and Configure Bootloader (GRUB + grub-btrfs)
echo "Installing bootloader and configuring GRUB..."
arch-chroot /mnt /bin/bash <<'CHROOT_EOF'
pacman -S --noconfirm grub efibootmgr grub-btrfs

# Install GRUB for UEFI
grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=GRUB

# Generate the main GRUB config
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
cp -r "$SCRIPT_DIR" /mnt/home/Ophidian/dotfiles

# Enter chroot to fix ownership and create symlinks
arch-chroot /mnt /bin/bash <<'CHROOT_EOF'
chown -R Ophidian:Ophidian /home/Ophidian/dotfiles

# System-level symlink for Greetd
mkdir -p /etc/greetd
ln -sf /home/Ophidian/dotfiles/config/greetd/config.toml /etc/greetd/config.toml

# User-level symlinks
sudo -u Ophidian bash -c '
  mkdir -p ~/.config
  ln -sf ~/dotfiles/config/hypr ~/.config/hypr
  ln -sf ~/dotfiles/config/waybar ~/.config/waybar
  ln -sf ~/dotfiles/config/mako ~/.config/mako
  ln -sf ~/dotfiles/config/gtk-3.0 ~/.config/gtk-3.0
  ln -sf ~/dotfiles/config/gtk-4.0 ~/.config/gtk-4.0
'

# Set dark theme for GTK apps (requires dbus in chroot)
sudo -u Ophidian dbus-run-session gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
sudo -u Ophidian dbus-run-session gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
sudo -u Ophidian dbus-run-session gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
CHROOT_EOF
