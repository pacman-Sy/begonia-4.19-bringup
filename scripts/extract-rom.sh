#!/usr/bin/env bash
#
# Extract vendor.img from a block-OTA ROM zip (Lunaris-AOSP begonia layout).
#
# Usage:
#   ./scripts/extract-rom.sh [ROM.zip] [OUTDIR]
#
# Defaults:
#   ROM.zip = /content/roms/Lunaris-AOSP-begonia-3.12-VANILLA-2026091306.zip
#   OUTDIR  = ./rom
#
# Dependencies: unzip, brotli, python3, debugfs (e2fsprogs)
#
set -euo pipefail

ROM="${1:-/content/roms/Lunaris-AOSP-begonia-3.12-VANILLA-2026091306.zip}"
OUT="${2:-rom}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$OUT"
echo ">> extracting vendor OTA blob from $ROM"
unzip -o -j "$ROM" vendor.new.dat.br vendor.transfer.list -d "$OUT" >/dev/null

echo ">> brotli"
brotli -d -k -f "$OUT/vendor.new.dat.br"

if [[ ! -f "$OUT/sdat2img.py" ]]; then
  curl -fsSL https://raw.githubusercontent.com/xpirt/sdat2img/master/sdat2img.py \
    -o "$OUT/sdat2img.py"
fi

echo ">> sdat2img"
python3 "$OUT/sdat2img.py" "$OUT/vendor.transfer.list" "$OUT/vendor.new.dat" \
  "$OUT/vendor.img" >/dev/null

echo ">> rdump /vendor filesystem"
rm -rf "$OUT/vendor_fs"
mkdir -p "$OUT/vendor_fs"
debugfs -R "rdump / $PWD/$OUT/vendor_fs" "$OUT/vendor.img" >/dev/null 2>&1

echo ">> done"
ls -l "$OUT/vendor.img"
du -sh "$OUT/vendor_fs"
