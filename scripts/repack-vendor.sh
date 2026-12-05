#!/usr/bin/env bash
#
# Sync a vendor blob tree into an extracted vendor.img (in place).
#
# Compares the /vendor content of the vendor tree with the filesystem
# extracted from the image and rewrites only the files that differ or are
# missing. The image keeps its size and filesystem.
#
# Usage:
#   ./scripts/repack-vendor.sh VENDOR_IMG VENDOR_TREE_VENDOR_DIR [VENDOR_FS_DIR]
#
# Arguments:
#   VENDOR_IMG              ext4 vendor image (will be modified!)
#   VENDOR_TREE_VENDOR_DIR  the tree's proprietary/vendor directory
#   VENDOR_FS_DIR           extracted copy of the image for diffing
#                           (default: sibling directory VENDOR_IMG.fs)
#
# Dependencies: debugfs, e2fsck (e2fsprogs), diff
#
set -euo pipefail

IMG="${1:?usage: repack-vendor.sh VENDOR_IMG VENDOR_TREE_VENDOR_DIR [VENDOR_FS_DIR]}"
TREE="${2:?usage: repack-vendor.sh VENDOR_IMG VENDOR_TREE_VENDOR_DIR [VENDOR_FS_DIR]}"
FS="${3:-${IMG}.fs}"

[[ -f "$IMG" ]]  || { echo "no image: $IMG" >&2; exit 1; }
[[ -d "$TREE" ]] || { echo "no vendor tree: $TREE" >&2; exit 1; }
[[ -d "$FS" ]]   || { echo "no extracted fs: $FS (run extract-rom.sh first)" >&2; exit 1; }

dbg() { debugfs -w -R "$1" "$IMG" >/dev/null 2>&1 || true; }

# Collect the files that need writing: path relative to /vendor.
mapfile -t FILES < <(
  diff -rq --no-dereference "$TREE" "$FS" 2>/dev/null |
  awk -v tree="$TREE" -v fs="$FS" '
    /^Files / {
      split($0, a, " and ");
      p = a[1]; sub("^Files " tree "/", "", p);
      print p; next
    }
    /^Only in / {
      # "Only in $TREE/sub: name" -> sub/name
      line = $0; sub("^Only in ", "", line);
      split(line, a, ": ");
      dir = a[1]; name = a[2];
      if (index(dir, tree) == 1) {
        sub("^" tree "/?", "", dir);
        print (dir == "" ? name : dir "/" name)
      }
    }
  ' | sort -u
)

if [[ ${#FILES[@]} -eq 0 ]]; then
  echo ">> vendor image already up to date"
  exit 0
fi

echo ">> syncing ${#FILES[@]} file(s) into $IMG"
for rel in "${FILES[@]}"; do
  src="$TREE/$rel"
  [[ -f "$src" ]] || continue
  echo "   $rel"
  dbg "rm /$rel"
  dbg "write $src /$rel"
  if [[ -x "$src" ]]; then
    dbg "sif /$rel mode 0100755"
  else
    dbg "sif /$rel mode 0100644"
  fi
done

echo ">> e2fsck"
e2fsck -fy "$IMG" >/dev/null 2>&1 || true
echo ">> done"
