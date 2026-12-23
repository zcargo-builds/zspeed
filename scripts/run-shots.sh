#!/usr/bin/env bash
# Build-time driver: create the two App Store screenshot sizes on simulators,
# install the app, and run the capture tour. Fails loudly if a target size
# cannot be produced.
set -uo pipefail
APPDIR="${APPDIR:-$PWD/app}"
[ -d "$APPDIR" ] || APPDIR="$PWD"
APP="$(find "$APPDIR/build/ios" -maxdepth 3 -type d -name Runner.app 2>/dev/null | head -1)"
if [ -z "$APP" ]; then
  echo "::error::Runner.app not found; build/ios contains:"
  find "$APPDIR/build/ios" -maxdepth 2 2>/dev/null | head -30
  exit 1
fi
OUT="$PWD/out"
mkdir -p "$OUT"
echo "app bundle: $APP"; ls -la "$APP" | head -5
echo "=== xcode ==="; xcodebuild -version 2>&1 | head -3
echo "=== runtimes ==="; xcrun simctl list runtimes

pick_runtime() {
  xcrun simctl list runtimes --json | python3 -c '
import json,sys
d=json.load(sys.stdin)["runtimes"]
ios=[r for r in d if r.get("isAvailable") and "iOS" in r.get("identifier","")]
ios.sort(key=lambda r: r.get("version",""))
print(ios[-1]["identifier"] if ios else "")'
}

pick_device() { # $1 = exact device name
  xcrun simctl list devicetypes --json | python3 -c '
import json,sys
name=sys.argv[1]
for t in json.load(sys.stdin)["devicetypes"]:
    if t.get("name")==name:
        print(t["identifier"]); break' "$1"
}

RUNTIME="$(pick_runtime)"
echo "runtime: $RUNTIME"

# $1 = label, $2.. = candidate device names, best first
run_set() {
  local label="$1"; shift
  local dev="" name udid
  for name in "$@"; do
    dev="$(pick_device "$name")"
    [ -z "$dev" ] && continue
    udid="$(xcrun simctl create "shots-$label" "$dev" "$RUNTIME" 2>/dev/null)"
    if [ -n "$udid" ] && [ -d "/Users/$(whoami)/Library/Developer/CoreSimulator/Devices/$udid" -o -n "$(xcrun simctl list devices | grep "$udid")" ]; then
      echo "[$label] using $name ($udid)"
      break
    fi
    echo "[$label] $name not compatible with $RUNTIME"
    udid=""
  done
  if [ -z "$udid" ]; then echo "::error::no compatible simulator for $label"; return 1; fi
  xcrun simctl boot "$udid" 2>&1 || true
  xcrun simctl bootstatus "$udid" -b 2>&1 | tail -2
  xcrun simctl status_bar "$udid" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 2>&1 || true
  xcrun simctl install "$udid" "$APP" 2>&1
  bash scripts/tour.sh "$udid" "$OUT" "$label"
}

run_set "67" "iPhone 16 Plus" "iPhone 15 Plus" "iPhone 15 Pro Max" "iPhone 14 Pro Max" "iPhone 16 Pro Max" "iPhone 17 Pro Max"
run_set "65" "iPhone 11 Pro Max" "iPhone Xs Max" "iPhone 12 Pro Max" "iPhone 14 Plus"

echo "=== results ==="
ls -la "$OUT"
for f in "$OUT"/*.png; do
  printf "%-40s " "$(basename "$f")"
  file -b "$f" | cut -d, -f2
done
