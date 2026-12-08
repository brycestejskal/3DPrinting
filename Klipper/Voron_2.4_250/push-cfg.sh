#!/usr/bin/env bash
# Copy this folder's Klipper cfg files onto the Voron Pi.
# Leaves fluidd.cfg, moonraker.conf, variables.cfg and anything else on the Pi alone.
#
# Safety:
#  * Old copies of any file that gets overwritten go to <config dir>_backups/<timestamp>/
#    (outside the config dir, so Klipper/Fluidd never load them).
#  * printer.cfg holds the SAVE_CONFIG block (Beacon model, bed mesh profiles,
#    PID...). If the Pi's block differs from the repo's, the push is refused so
#    you do not silently lose calibration. Copy the Pi's printer.cfg into the
#    repo first, or run with FORCE=1 to overwrite anyway.
#
# Usage: ./push-cfg.sh [-n|--dry-run]      (env: VORON_SSH, VORON_CFG_DIR, FORCE=1)
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
host="${VORON_SSH:-voron}"
dest="${VORON_CFG_DIR:-/home/pi/printer_data/config}"
dest="${dest%/}"
stamp="$(date +%Y%m%d-%H%M%S)"
backup="${dest}_backups/${stamp}"

dry=()
if [[ "${1:-}" == "-n" || "${1:-}" == "--dry-run" ]]; then
    dry=(--dry-run)
fi

marker='^#\*# <-* SAVE_CONFIG'
local_auto="$(sed -n "/${marker}/,\$p" "$dir/printer.cfg")"
remote_auto="$(ssh "$host" "[ -f '${dest}/printer.cfg' ] && sed -n '/${marker}/,\$p' '${dest}/printer.cfg' || true")"
if [[ "$local_auto" != "$remote_auto" && "${FORCE:-0}" != "1" ]]; then
    echo "REFUSING: the SAVE_CONFIG block on ${host}:${dest}/printer.cfg differs from the repo's." >&2
    echo "Copy it into the repo first (scp ${host}:${dest}/printer.cfg ...) or re-run with FORCE=1." >&2
    exit 1
fi

rsync -av --checksum --backup --backup-dir="$backup" ${dry[@]+"${dry[@]}"} "$dir"/*.cfg "${host}:${dest}/"
echo "Push done. Backups of replaced files (if any): ${host}:${backup}/"
echo "Restart Klipper (RESTART / FIRMWARE_RESTART) to load the new config."
