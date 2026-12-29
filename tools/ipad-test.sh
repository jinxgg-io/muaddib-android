#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../tests/apple"
xcodegen generate
pair=$(xcrun simctl list devices available -j | python3 -c '
import sys, json
devices = json.load(sys.stdin)["devices"]
ipads = [(d["deviceTypeIdentifier"], runtime) for runtime, entries in devices.items()
         if ".iOS-" in runtime for d in entries if d["name"].startswith("iPad") and d["isAvailable"]]
if not ipads:
    sys.exit("Install an iPad simulator in Xcode.")
print(*ipads[-1])')
read -r model runtime <<< "$pair"
device=$(xcrun simctl create "Study CI $$" "$model" "$runtime")
trap 'xcrun simctl delete "$device"' EXIT
xcrun simctl bootstatus "$device" -b
xcodebuild test -project MuadDib.xcodeproj -scheme Study \
  -destination "platform=iOS Simulator,id=$device" \
  -parallel-testing-enabled NO -resultBundlePath "${RUNNER_TEMP:-$TMPDIR}/Study-$$.xcresult"
