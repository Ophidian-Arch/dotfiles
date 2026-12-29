# Ophidian

A lean, modular Arch Linux + Hyprland desktop and installer. No AUR packages, except the legacy NVIDIA driver.

## Install

**The installer erases the disk you choose. Back up first.**

Boot the stock Arch ISO (UEFI or BIOS), connect to the internet
(`iwctl` for Wi-Fi), then run:

    curl -fsSL https://raw.githubusercontent.com/Ophidian-Arch/dotfiles/main/boot.sh | bash

A menu asks for your user, computer name, password (also used for root),
timezone, language, tier, encryption and disk.

## Status

Tested mainly in virtual machines. A fresh install on real hardware is
still to be tested.
NVIDIA support has only been tested in a VM with a faked GPU.

Turn Secure Boot off in firmware first.

## Features

- Hyprland, Waybar, Fuzzel menus, Mako notifications, Kitty, Thunar
- Screenshots with Satty, clipboard history, screen lock and idle suspend
- fcitx5 input methods (add yours in `fcitx5-configtool`)
- IPA symbols on AltGr, EasyEffects on at login
- Btrfs, ZRAM, ufw firewall, Timeshift snapshots in the GRUB menu

## Tiers and hardware

- **Standard:** the desktop.
- **Full:** adds Steam, Reaper, ArtCraft and 32-bit graphics libraries.
- **Hardware hooks:** `hardware/match.sh` runs a fix script only on the
  matching computer model.

## Disk encryption (LUKS)

Off by default. It asks for your passphrase twice at each boot, and the
first prompt uses a US keyboard layout. For full protection, **shut down
instead of suspending**. TRIM is not passed through.

**Back up the LUKS header** and keep the file private, on another drive.
Find your `crypto_LUKS` partition with `lsblk -f`, then run (example device):

    sudo cryptsetup luksHeaderBackup /dev/nvme0n1p2 --header-backup-file luks-header.img

## Commands

- `dots-pull`: update the dotfiles and reload the desktop.
- `dots-push`: review, commit and push (needs write access).
- `dots-upgrade`: snapshot the system (not /home), then `pacman -Syu`.
  It does not update AUR packages.
- `dots-nvidia-rebuild`: legacy NVIDIA only. Run after `dots-pull` brings
  new driver pins.

## Keys

Tap SUPER: launcher. SUPER + Q terminal, C close, F files, B browser,
V clipboard, S screenshot, CTRL+L lock.

## License

MIT (see `LICENSE`). Wallpaper credits are in `assets/CREDITS.md`.
