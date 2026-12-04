#!/usr/bin/env bash
# Factory reset of the pedal configuration: restore backup/supersetup onto the
# MIDICAPTAIN volume (replacing all page files, removing extra ones), then eject.
# Firmware is NOT touched.
#
# Usage: script/reset.sh [--yes] [--no-eject]
#   --yes       do not ask for confirmation
#   --no-eject  leave the volume mounted
set -euo pipefail
# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

ASSUME_YES=0
EJECT=1
for arg in "$@"; do
  case "$arg" in
    --yes) ASSUME_YES=1 ;;
    --no-eject) EJECT=0 ;;
    -h|--help) sed -n '2,9p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "Unknown option: $arg" ;;
  esac
done

require_device
ls "$BACKUP_DIR"/*.txt >/dev/null 2>&1 || die "No factory files in $BACKUP_DIR"

if [ "$ASSUME_YES" -ne 1 ]; then
  echo "This will overwrite ALL page files in $DEVICE_DIR with the factory backup."
  printf "Continue? [y/N] "
  read -r answer
  case "$answer" in y|Y|yes|YES) ;; *) echo "Aborted."; exit 1 ;; esac
fi

echo "Restoring $BACKUP_DIR -> $DEVICE_DIR"
copy_pages "$BACKUP_DIR"
prune_pages "$BACKUP_DIR"

verify_pages "$BACKUP_DIR" || die "Verification failed: files on the pedal differ from the backup."
echo "Verified: all files match the factory backup."

[ "$EJECT" -eq 1 ] && eject_device
echo "Done. Reboot the pedal to load the factory configuration."
