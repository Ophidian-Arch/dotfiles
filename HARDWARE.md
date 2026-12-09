# Hardware-specific items (detected by the install script)

Packages (not in packages-common.txt):
- linux-firmware
- mesa (and the GPU driver for Intel, AMD or NVIDIA)
- intel-ucode or amd-ucode (CPU microcode)
- brightnessctl (only if the machine has a backlight)
- efibootmgr, grub, grub-btrfs (boot setup; UEFI only for efibootmgr)

Settings:
- Disk name (the VM uses /dev/vda; do not hard-code it)
- keyboard-name in config/waybar/config.jsonc (hyprland/language module)
- Battery and temperature modules: Waybar disables them when missing

To retest on real hardware:
- hyprpaper (wallpaper): failed in the VM with a buffer allocation error
- hyprlauncher: same error in the VM; fuzzel is used instead
