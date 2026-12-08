#!/usr/bin/env bash
# Copy this folder's Klipper cfg files onto the Voron Pi.
# Leaves fluidd.cfg, moonraker.conf, and anything else on the Pi alone.
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
host="${VORON_SSH:-voron}"
dest="/home/pi/printer_data/config/"

rsync -av --checksum "$dir"/*.cfg "${host}:${dest}"
