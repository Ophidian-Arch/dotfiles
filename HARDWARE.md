# Hardware Test Matrix & Notes

## Machine 1: The Acer (Legacy Test)
- **CPU:** Intel (Integrated Graphics Only)
- **Boot Mode:** Likely BIOS (but tests UEFI fallback)
- **Notes:** Will not use NVIDIA drivers. Tests the basic Mesa/i915 setup.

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
