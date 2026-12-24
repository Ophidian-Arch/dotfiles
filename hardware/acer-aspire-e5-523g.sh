#!/bin/bash
# HARDWARE-SPECIFIC: Acer Aspire E5-523G
set -euo pipefail
grub_file=${1:-/etc/default/grub}
want='^GRUB_CMDLINE_LINUX_DEFAULT=.*systemd\.tpm2_wait=0'
# Skip the long TPM device wait at boot
if ! grep -q "$want" "$grub_file"; then
    sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT="[^"]*/& systemd.tpm2_wait=0/' "$grub_file"
fi
# Fail if the parameter still isn't there
grep -q "$want" "$grub_file"
