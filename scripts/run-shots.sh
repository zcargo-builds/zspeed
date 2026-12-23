#!/usr/bin/env bash
set -uo pipefail
APPDIR="${APPDIR:-$PWD/app}"
[ -d "$APPDIR" ] || APPDIR="$PWD"
APP="$APPDIR/build/ios/iphonesimulator/Runner.app"
OUT="$PWD/out"
mkdir -p "$OUT"
echo "app bundle: $APP"; ls -la "$APP" | head -5

pick_runtime() {
  xcrun simctl list runtimes --json | python3 -c '
import json,sys
d=json.load(sys.stdin)["runtimes"]
ios=[r for r in d if r.get("isAvailable") and "iOS" in r.get("identifier","")]
print(ios[-1]["identifier"] if ios else "")'
}

pick_device() { # $1 = regex over the human device name, e.g. '^iPhone 16 Plus$'
  xcrun simctl list devicetypes --json | python3 -c '
import json,sys,re
pat=re.compile(sys.argv[1])
d=json.load(sys.stdin)["devicetypes"]
for t in d:
    if pat.search(t.get("name","")):
        print(t["identifier"]); break' "$1"
}

RUNTIME="$(pick_runtime)"
echo "runtime: $RUNTIME"
echo "--- device types ---"
xcrun simctl list devicetypes | grep -i iphone | tail -40

run_set() { # $1 = label, $2 = device regex
  local label="$1" pattern="$2"
  local dev
  dev="$(pick_device "$pattern")"
  echo "[$label] device type: $dev"
  if [ -z "$dev" ]; then echo "::error::no device type for $label"; return 1; fi
  local udid
  udid="$(xcrun simctl create "shots-$label" "$dev" "$RUNTIME" 2>&1)"
  echo "[$label] udid: $udid"
  xcrun simctl boot "$udid" 2>&1 || true
  xcrun simctl bootstatus "$udid" -b || true
  xcrun simctl status_bar "$udid" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 2>&1 || true
  xcrun simctl install "$udid" "$APP" 2>&1
  bash scripts/tour.sh "$udid" "$OUT" "$label"
}

run_set "67" "^(iPhone 16 Plus|iPhone 15 Plus|iPhone 15 Pro Max|iPhone 14 Pro Max)$"
run_set "65" "^(iPhone 11 Pro Max|iPhone Xs Max)$"

echo "=== results ==="
ls -la "$OUT"
for f in "$OUT"/*.png; do sips -g pixelWidth -g pixelHeight "$f" | tr '\n' ' '; echo; done
