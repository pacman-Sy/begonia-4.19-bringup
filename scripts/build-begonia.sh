#!/usr/bin/env bash
#
# Build the begonia (Redmi Note 8 Pro / MT6785) kernel.
#
# Usage:
#   ./scripts/build-begonia.sh                 # generic cross build
#   OUT=out-jobs JOBS=8 ./scripts/build-begonia.sh
#
# Environment:
#   OUT      output directory (default: out)
#   JOBS     parallel jobs (default: nproc)
#   DEFCONFIG  (default: begonia_defconfig)
#   CC/LD/AR/NM/OBJCOPY/OBJDUMP  toolchain overrides
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

OUT="${OUT:-out}"
JOBS="${JOBS:-$(nproc)}"
DEFCONFIG="${DEFCONFIG:-begonia_defconfig}"

# --- toolchain defaults -----------------------------------------------------
# Anything not set here falls back to the caller's PATH.
export CC="${CC:-clang}"
export LD="${LD:-ld.lld}"
export AR="${AR:-llvm-ar}"
export NM="${NM:-llvm-nm}"
export OBJCOPY="${OBJCOPY:-llvm-objcopy}"
export OBJDUMP="${OBJDUMP:-llvm-objdump}"
export STRIP="${STRIP:-llvm-strip}"
export CLANG_TRIPLE="${CLANG_TRIPLE:-aarch64-linux-gnu-}"
export CROSS_COMPILE="${CROSS_COMPILE:-aarch64-linux-gnu-}"
export CROSS_COMPILE_ARM32="${CROSS_COMPILE_ARM32:-arm-linux-gnueabi-}"

MAKE_ARGS=(
  -j"$JOBS"
  O="$OUT"
  ARCH=arm64
  CC="$CC"
  LD="$LD"
  AR="$AR"
  NM="$NM"
  OBJCOPY="$OBJCOPY"
  OBJDUMP="$OBJDUMP"
  STRIP="$STRIP"
  CLANG_TRIPLE="$CLANG_TRIPLE"
  CROSS_COMPILE="$CROSS_COMPILE"
  CROSS_COMPILE_ARM32="$CROSS_COMPILE_ARM32"
)

echo ">> configuring ($DEFCONFIG)"
make "${MAKE_ARGS[@]}" "$DEFCONFIG"

echo ">> building Image.gz-dtb + dtbs"
make "${MAKE_ARGS[@]}" Image.gz-dtb dtbs

echo ">> artifacts"
for f in \
  "$OUT/arch/arm64/boot/Image.gz-dtb" \
  "$OUT/arch/arm64/boot/dts/mediatek/mt6785.dtb" \
  "$OUT/arch/arm64/boot/dts/mediatek/begonia.dtbo"; do
  if [[ -f "$f" ]]; then
    printf '   %-64s %s\n' "$f" "$(stat -c %s "$f") bytes"
  else
    echo "   MISSING: $f" >&2
    exit 1
  fi
done
