# Hardware Test Matrix & Notes

## Machine 1: The Acer (Main Physical Machine)
- **CPU/GPU:** AMD Stoney, Radeon R5 (`radeonsi`), 2 cores
- **Boot Mode:** UEFI
- **Display:** 1366x768
- **Notes:** Real 3D acceleration confirmed.
- **TPM boot delay:** Boot waited about 90 s for a TPM device.
  Fix: add `systemd.tpm2_wait=0` to `GRUB_CMDLINE_LINUX_DEFAULT`
  in `/etc/default/grub`, then run
  `sudo grub-mkconfig -o /boot/grub/grub.cfg` and reboot.
  Boot time went from 2 min 7 s to about 42 s. Acer only.
- **Suspend:** Use the default `deep` (S3) mode: `systemctl suspend`
  suspends and resumes cleanly, and the lock screen shows on resume.
  A keyboard key wakes it; the touchpad (I2C, ELAN0501) does not.
  `s2idle` fails: `amdgpu` returns error -22, the kernel aborts and wakes
  at once, so do not select it. Acer only.

## Machine 2: Alienware (GTX 1060)
- **CPU:** Intel + NVIDIA GTX 1060 (Pascal)
- **Boot Mode:** UEFI
- **Notes:** Requires the proprietary `nvidia` driver. Tests hybrid graphics and PRIME.

## Machine 3: Alienware (RTX 2080 Super)
- **CPU:** Intel + NVIDIA RTX 2080 Super (Turing)
- **Boot Mode:** UEFI
- **Notes:** Uses the same `nvidia` driver. Requires `nvidia_drm.modeset=1` for Wayland.

## VM (Development Environment)
- **GPU:** Virtio (Software Rendering)
- **Notes:** Does not test 3D acceleration, hyprpaper, or blur.

## Retest on Real Hardware
- [ ] Hyprpaper (wallpaper)
- [ ] EasyEffects (if it renders without MESA-EGL errors)
- [ ] 3D acceleration (glxinfo -B should show the real GPU)
- [ ] Bluetooth and Wi-Fi (using nm-applet / blueman)
- [ ] Battery / Backlight controls (Waybar modules)
