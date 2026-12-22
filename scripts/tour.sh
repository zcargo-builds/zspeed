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
xcrun simctl launch "$UDID" com.zspeed.app 2>&1 || true
shot 01-launch 4
shot 02-launch 3
shot 03-launch 4
tree 03

# Screen is 430x932 points on the 6.7" device, 414x896 on the 6.5".
SIZE=$(xcrun simctl io "$UDID" enumerate 2>/dev/null | head -20 || true)
echo "[tour] device info: $SIZE"

# Bottom navigation: five tabs evenly spaced.
tap 43 880 3;  shot 10-tab0
tap 129 880 3; shot 11-tab1
tap 215 880 3; shot 12-tab2
tap 301 880 3; shot 13-tab3
tap 387 880 3; shot 14-tab4
tree 14

# Back to home, then open the first vendor card.
tap 43 880 2
tap 215 470 5; shot 20-vendor
tree 20
swipe 8 500 400 500
shot 21-after-back 3
echo "[tour] done"
