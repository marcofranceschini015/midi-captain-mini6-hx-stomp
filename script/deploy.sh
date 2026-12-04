#!/usr/bin/env bash
# Copy src/*.txt to the MIDICAPTAIN volume (supersetup folder), then eject it.
#
# Usage: script/deploy.sh [--prune] [--no-eject]
#   --prune     also delete page*.txt on the pedal that are not in src/
#               (otherwise leftover factory pages stay and BANK+ walks into them)
#   --no-eject  leave the volume mounted
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

PRUNE=0
EJECT=1
for arg in "$@"; do
  case "$arg" in
    --prune) PRUNE=1 ;;
    --no-eject) EJECT=0 ;;
    -h|--help) sed -n '2,8p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "Unknown option: $arg" ;;
  esac
done

require_device
ls "$SRC_DIR"/*.txt >/dev/null 2>&1 || die "No .txt files in $SRC_DIR"

echo "Deploying $SRC_DIR -> $DEVICE_DIR"
copy_pages "$SRC_DIR"
[ "$PRUNE" -eq 1 ] && prune_pages "$SRC_DIR"

verify_pages "$SRC_DIR" || die "Verification failed: files on the pedal differ from src/."
echo "Verified: all files match."

[ "$EJECT" -eq 1 ] && eject_device
echo "Done. Reboot the pedal to load the new configuration."
