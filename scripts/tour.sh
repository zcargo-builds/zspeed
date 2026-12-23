#!/usr/bin/env bash
# Drive the ZSpeed app on a booted simulator and capture screenshots.
# Usage: tour.sh <UDID> <OUTDIR> <prefix>
set -uo pipefail
UDID="$1"; OUT="$2"; PREFIX="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$OUT"

shot() {
  local name="$1" wait="${2:-1}"
  sleep "$wait"
  xcrun simctl io "$UDID" screenshot "$OUT/${PREFIX}-${name}.png" >/dev/null 2>&1
  printf "[shot] %s-%s.png " "$PREFIX" "$name"
  file -b "$OUT/${PREFIX}-${name}.png" | cut -d, -f2
}
tree() { idb ui describe-all --udid "$UDID" > "$OUT/${PREFIX}-tree-$1.json" 2>&1 || true; echo "[tree] $1 ($(wc -c < "$OUT/${PREFIX}-tree-$1.json") bytes)"; }
tap_xy() { idb ui tap --udid "$UDID" "$1" "$2" >/dev/null 2>&1; echo "[tap] $1,$2"; sleep "${3:-2}"; }
swipe() { idb ui swipe --udid "$UDID" "$1" "$2" "$3" "$4" --duration 0.25 >/dev/null 2>&1; echo "[swipe] $1,$2 -> $3,$4"; sleep 2; }

# tap_label <label> <tree-tag> [role]
tap_label() {
  local coords
  coords="$(python3 "$HERE/tap_label.py" "$OUT/${PREFIX}-tree-$2.json" "$1" "${3:-}" 2>/dev/null)"
  if [ -n "$coords" ]; then
    tap_xy $coords 2
    return 0
  fi
  echo "[tap_label] no element matching '$1'"
  return 1
}

echo "[tour] launch"
xcrun simctl launch --console "$UDID" com.zspeed.app > "$OUT/${PREFIX}-console.log" 2>&1 &
LPID=$!
sleep 25
kill $LPID 2>/dev/null || true
wait $LPID 2>/dev/null || true
echo "[tour] console ($(wc -c < "$OUT/${PREFIX}-console.log" 2>/dev/null || echo 0) bytes):"
tail -60 "$OUT/${PREFIX}-console.log" 2>/dev/null || true
xcrun simctl spawn "$UDID" log show --last 2m --style compact 2>/dev/null | grep -iE "flutter|Runner|zspeed|assert" | tail -40 > "$OUT/${PREFIX}-system.log" || true
echo "[tour] system log: $(wc -l < "$OUT/${PREFIX}-system.log" 2>/dev/null || echo 0) lines"

shot 01-launch 1
tree 01

# The iOS notification permission dialog shows up a few seconds in; poll for it.
for i in 1 2 3 4 5 6; do
  tree "dlg$i"
  if tap_label "Don't Allow" "dlg$i" button; then echo "[tour] dismissed permission dialog"; break; fi
  sleep 3
done
sleep 2
shot 02-home 1
tree 02

# Walk the customer shell tabs by their labels.
tap_label "Browse" 02 || tap_xy 161 880
shot 03-browse 3; tree 03
tap_label "Cart" 03 || tap_xy 269 880
shot 04-cart 3; tree 04
tap_label "Track Order" 04 || tap_xy 376 880
shot 05-tracking 3; tree 05
tap_label "Home" 05 || tap_xy 54 880
shot 06-home-again 3; tree 06

# Open the first vendor card on the home list.
tap_xy 215 500 6
shot 07-vendor 4; tree 07
swipe 215 700 215 250
shot 08-vendor-scrolled 3; tree 08
echo "[tour] done"
