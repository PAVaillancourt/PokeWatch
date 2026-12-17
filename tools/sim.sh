#!/bin/bash
# Build PokeWatch and run it in the Connect IQ simulator.
# Usage: tools/sim.sh [size]   size: 208 | 218 | 240 | 260 | 280 | rect   (default 240)
#        tools/sim.sh all      cycle through every size, Enter to go to the next
set -e
cd "$(dirname "$0")/.."
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" 2>/dev/null)"
[ -d "$SDK" ] || SDK="$(ls -d "$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks/"*/ | tail -1)"
KEY="${KEY:-../rsa/developer_key.der}"

device_for() {
  case "$1" in
    208) echo fr55 ;; 218) echo fenix5s ;; 240) echo vivoactive3 ;;
    260) echo fenix6 ;; 280) echo enduro ;; rect) echo venusq ;;
    *) echo "$1" ;;  # any device id from manifest.xml
  esac
}

run() {
  local dev; dev=$(device_for "$1")
  echo "== $1 -> $dev"
  "$SDK/bin/monkeyc" -f monkey.jungle -d "$dev" -y "$KEY" -o "bin/sim-$dev.prg" -w 2>&1 | grep -v "^WARNING" || true
  pgrep -f "ConnectIQ.app/Contents/MacOS/simulator" >/dev/null || { "$SDK/bin/connectiq" >/dev/null 2>&1 & sleep 6; }
  "$SDK/bin/monkeydo" "bin/sim-$dev.prg" "$dev" &
  MD=$!
}

mkdir -p bin
if [ "$1" = all ]; then
  for s in 208 218 240 260 280 rect; do
    run "$s"; read -r -p "Enter for next size..." _; kill $MD 2>/dev/null || true
  done
else
  run "${1:-240}"; wait $MD
fi
