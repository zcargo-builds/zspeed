#!/usr/bin/env bash
# Drive the ZSpeed app on a booted simulator and capture screenshots.
# Usage: tour.sh <UDID> <OUTDIR> <prefix>
set -uo pipefail
UDID="$1"; OUT="$2"; PREFIX="$3"
mkdir -p "$OUT"
shot() {
  local name="$1" wait="${2:-1}"
  sleep "$wait"
  xcrun simctl io "$UDID" screenshot "$OUT/${PREFIX}-${name}.png" >/dev/null 2>&1
  local dims
  dims=$(sips -g pixelWidth -g pixelHeight "$OUT/${PREFIX}-${name}.png" 2>/dev/null | awk '/pixel/{printf "%s ", $2}')
  echo "[shot] ${PREFIX}-${name}.png ${dims}"
}
tree() { idb ui describe-all --udid "$UDID" > "$OUT/${PREFIX}-tree-$1.json" 2>&1 || true; echo "[tree] $1 -> $(wc -c < "$OUT/${PREFIX}-tree-$1.json") bytes"; }
tap() { idb ui tap --udid "$UDID" "$1" "$2" >/dev/null 2>&1; echo "[tap] $1,$2"; sleep "${3:-2}"; }
swipe() { idb ui swipe --udid "$UDID" "$1" "$2" "$3" "$4" --duration 0.25 >/dev/null 2>&1; echo "[swipe] $1,$2 -> $3,$4"; sleep 2; }

echo "[tour] launch"
xcrun simctl launch "$UDID" com.zspeed.app 2>&1 | tee "$OUT/${PREFIX}-launch.txt" || true
sleep 10
echo "[tour] running processes:"
xcrun simctl spawn "$UDID" launchctl list 2>/dev/null | grep -i zspeed | tee -a "$OUT/${PREFIX}-launch.txt" || echo "app not in launchctl list" | tee -a "$OUT/${PREFIX}-launch.txt"
shot 01-launch 1
shot 02-launch 3
shot 03-launch 4
tree 03

# Dismiss any startup dialog / promo banner without touching a real control.
tap 215 120 2
shot 04-after-dismiss 2
tree 04

# Bottom navigation: five tabs evenly spaced across a 430pt-wide screen.
tap 43 880 3;  shot 10-tab0
tap 129 880 3; shot 11-tab1
tap 215 880 3; shot 12-tab2
tap 301 880 3; shot 13-tab3
tap 387 880 3; shot 14-tab4
tree 14

# Back to the browse tab, open the first vendor card, then scroll the menu.
tap 43 880 2
tap 215 470 5
shot 20-vendor
tree 20
swipe 215 700 215 300
shot 21-vendor-scrolled 3

# Crash / log evidence for the whole run
xcrun simctl spawn "$UDID" log show --last 5m --predicate 'processImagePath CONTAINS "Runner" OR senderImagePath CONTAINS "Runner"' --style compact > "$OUT/${PREFIX}-system.log" 2>&1 || true
mkdir -p "$OUT/crashes" && cp -v ~/Library/Logs/DiagnosticReports/*Runner* "$OUT/crashes/" 2>/dev/null | head -5 || echo "no crash reports"
echo "[tour] done"
