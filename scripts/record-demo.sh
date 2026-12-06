#!/bin/zsh
# Records the website's demo video in the iOS simulator: launches the app
# with demo data, taps through the deck and kiosk mode, and saves the raw
# recording to build/demo/raw.mov.
#
# Usage: scripts/record-demo.sh <simulator-udid>
set -euo pipefail
cd "${0:A:h}/.."

UDID=$1
OUT=build/demo
mkdir -p $OUT
xcrun simctl spawn $UDID defaults write com.byHarshu.DevDeckIOS phoneKiosk -bool NO
xcrun simctl status_bar $UDID override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4

xcodebuild build-for-testing -quiet -workspace DevDeck.xcworkspace -scheme DevDeckIOS \
  -destination "id=$UDID" -derivedDataPath build/sim

xcrun simctl io $UDID recordVideo --codec=h264 --force $OUT/raw.mov &
RECORDER=$!
sleep 2
TEST_RUNNER_DEVDECK_RECORD_DEMO=1 xcodebuild test-without-building -quiet \
  -workspace DevDeck.xcworkspace -scheme DevDeckIOS -destination "id=$UDID" \
  -derivedDataPath build/sim -parallel-testing-enabled NO -only-testing:DevDeckIOSUITests/DemoVideoTests || true
kill -INT $RECORDER
wait $RECORDER || true
echo "Saved $OUT/raw.mov"
