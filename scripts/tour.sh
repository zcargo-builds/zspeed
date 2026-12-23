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

tap_label() { # <label> <tree-tag> [role]
  local coords
  coords="$(python3 "$HERE/tap_label.py" "$OUT/${PREFIX}-tree-$2.json" "$1" "${3:-}" 2>/dev/null)"
  if [ -n "$coords" ]; then tap_xy $coords 2; return 0; fi
  echo "[tap_label] no element matching '$1'"
  return 1
}

# Dismiss whatever startup sheet or system dialog is up.
dismiss() {
  local i tag
  for i in 1 2 3 4 5 6 7 8; do
    tag="dismiss$i"
    tree "$tag"
    for lbl in "Don" "I'll do this later" "Later" "Skip" "Not now" "Close"; do
      if tap_label "$lbl" "$tag" button; then echo "[tour] dismissed via '$lbl'"; sleep 2; continue 2; fi
    done
    sleep 2
  done
}

echo "[tour] launch"
xcrun simctl launch "$UDID" com.zspeed.app > "$OUT/${PREFIX}-launch.txt" 2>&1 || true
cat "$OUT/${PREFIX}-launch.txt"
sleep 12

dismiss
# The app asks for a delivery location right after sign-in; accept the default.
tree preloc
if tap_label "Confirm Location" preloc button; then echo "[tour] confirmed location"; sleep 5; fi
dismiss
shot 01-home 1
tree 01

tap_label "Browse" 01 || tap_xy 161 880
shot 02-browse 3; tree 02
tap_label "Cart" 02 || tap_xy 269 880
shot 03-cart 3; tree 03
tap_label "Track Order" 03 || tap_xy 376 880
shot 04-tracking 3; tree 04
tap_label "Home" 04 || tap_xy 54 880
shot 05-home 3; tree 05

# First vendor card on the home feed.
tap_label "الأندلس" 05 || tap_label "Etoile" 05 || tap_xy 270 730
shot 06-vendor 5; tree 06
swipe 215 700 215 300
shot 07-vendor-menu 3; tree 07
xcrun simctl spawn "$UDID" log show --last 4m --predicate 'process == "Runner"' --style compact > "$OUT/${PREFIX}-system.log" 2>&1 || true
echo "[tour] done"
