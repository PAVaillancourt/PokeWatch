#!/bin/bash
# Run the Monkey C unit tests (source/tests) in the simulator.
# Usage: tools/test.sh [size]   size: 208 | 218 | 240 | 260 | 280 | rect (default 240)
set -e
cd "$(dirname "$0")/.."
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" 2>/dev/null)"
[ -d "$SDK" ] || SDK="$(ls -d "$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks/"*/ | tail -1)"
KEY="${KEY:-../rsa/developer_key.der}"
case "${1:-240}" in
  208) DEV=fr55 ;; 218) DEV=fenix5s ;; 240) DEV=vivoactive3 ;;
  260) DEV=fenix6 ;; 280) DEV=enduro ;; rect) DEV=venusq ;; *) DEV="$1" ;;
esac
mkdir -p bin
rm -f "bin/test-$DEV.prg"
if ! "$SDK/bin/monkeyc" -f monkey.jungle -d "$DEV" -y "$KEY" -o "bin/test-$DEV.prg" --unit-test > bin/test-build.log 2>&1; then
  grep -v "^WARNING" bin/test-build.log
  echo "Test build failed"
  exit 1
fi
pgrep -f "ConnectIQ.app/Contents/MacOS/simulator" >/dev/null || { "$SDK/bin/connectiq" >/dev/null 2>&1 & sleep 8; }
# monkeydo -t prints the results and exits once the tests are done (its exit
# code is not reliable). The simulator sometimes misses the first run: retry.
LIMIT="$(command -v timeout || command -v gtimeout || true)"
[ -n "$LIMIT" ] && LIMIT="$LIMIT 90"
for attempt in 1 2 3; do
  OUT=$($LIMIT "$SDK/bin/monkeydo" "bin/test-$DEV.prg" "$DEV" -t 2>&1 || true)
  echo "$OUT" | grep -q "^RESULTS" && break
  sleep 3
done
echo "$OUT"
echo "$OUT" | grep -q "^PASSED" || exit 1
