#!/bin/bash
# PORTABLE: print this machine's hardware script name, or nothing
set -euo pipefail
dmi=${1:-/sys/class/dmi/id}
vendor=$(cat "$dmi/sys_vendor" 2>/dev/null || true)
product=$(cat "$dmi/product_name" 2>/dev/null || true)
case "$vendor:$product" in
    "Acer:Aspire E5-523G") echo acer-aspire-e5-523g.sh ;;
esac
