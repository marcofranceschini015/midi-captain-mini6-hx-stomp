#!/usr/bin/env bash
# Shared helpers for deploy.sh and reset.sh (sourced, not run directly).

VOLUME="${MIDICAPTAIN_VOLUME:-/Volumes/MIDICAPTAIN}"
DEVICE_DIR="$VOLUME/supersetup"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC_DIR="$ROOT/src"
BACKUP_DIR="$ROOT/backup/supersetup"

die() { echo "ERROR: $*" >&2; exit 1; }

require_device() {
  [ -d "$VOLUME" ] || die "Volume MIDICAPTAIN not found. Power on the pedal in USB Setup mode (hold key 1 while plugging USB) and try again."
  [ -d "$DEVICE_DIR" ] || die "Folder 'supersetup' not found on $VOLUME."
}

# Copy every page*.txt from $1 into the device. Prints NEW / REPLACED per file.
copy_pages() {
  local from="$1" f name
  for f in "$from"/*.txt; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    if [ -e "$DEVICE_DIR/$name" ]; then
      echo "  replaced  $name"
    else
      echo "  new       $name"
    fi
    cp -X "$f" "$DEVICE_DIR/$name"
  done
}

# Delete page*.txt on the device that do not exist in $1.
prune_pages() {
  local from="$1" f name
  for f in "$DEVICE_DIR"/page*.txt; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    if [ ! -e "$from/$name" ]; then
      echo "  removed   $name"
      rm -f "$f"
    fi
  done
}

# Check that every *.txt in $1 is byte-identical on the device.
verify_pages() {
  local from="$1" f name ok=0
  for f in "$from"/*.txt; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    cmp -s "$f" "$DEVICE_DIR/$name" || { echo "  MISMATCH  $name"; ok=1; }
  done
  return $ok
}

eject_device() {
  sync
  echo "Ejecting MIDICAPTAIN..."
  diskutil eject "$VOLUME"
}
