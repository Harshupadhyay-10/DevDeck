#!/bin/zsh
# Archives the iPhone and iPad app and uploads it to App Store Connect
# for TestFlight. The app record (bundle id com.byHarshu.DevDeckIOS) must
# already exist in App Store Connect, and Xcode must be signed in to the
# team's Apple account.
#
# Every upload needs a new build number, so it is taken from the time.
#
# Usage: scripts/testflight-ios.sh [--no-upload]
set -euo pipefail
cd "${0:A:h}/.."

TEAM_ID=4DY2FRD38G
BUILD=build/ios
ARCHIVE=$BUILD/DevDeckIOS.xcarchive
BUILD_NUMBER=$(date -u +%Y%m%d%H%M)
DESTINATION=upload
[[ "${1:-}" == "--no-upload" ]] && DESTINATION=export

rm -rf $BUILD
mkdir -p $BUILD

echo "Archiving build $BUILD_NUMBER..."
xcodebuild archive -quiet \
  -workspace DevDeck.xcworkspace -scheme DevDeckIOS -configuration Release \
  -destination 'generic/platform=iOS' -archivePath $ARCHIVE \
  CURRENT_PROJECT_VERSION=$BUILD_NUMBER \
  -allowProvisioningUpdates

cat > $BUILD/ExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DESTINATION</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

echo "Exporting ($DESTINATION)..."
xcodebuild -exportArchive -quiet -archivePath $ARCHIVE \
  -exportOptionsPlist $BUILD/ExportOptions.plist -exportPath $BUILD/export \
  -allowProvisioningUpdates

echo "Done: build $BUILD_NUMBER ($DESTINATION)."
