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

# 3. Detect GPU Vendor (Fixed with word boundaries and VM check)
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
