#!/bin/zsh
# Archives the iPhone and iPad app and uploads it to App Store Connect
# for TestFlight. The app record (bundle id com.byHarshu.DevDeckIOS) must
# already exist in App Store Connect, and Xcode must be signed in to the
# team's Apple account.
#
# The version (MARKETING_VERSION) and build (CURRENT_PROJECT_VERSION) come
# from the Xcode project. Builds count up 1, 2, 3 within a version. The
# build must have an entry in CHANGELOG.md, "## <version> (<build>)", whose
# text goes into TestFlight's What to Test. After a successful upload the
# build number in the project goes up by one, ready for the next build.
#
# Usage: scripts/testflight-ios.sh [--no-upload]
set -euo pipefail
cd "${0:A:h}/.."

TEAM_ID=4DY2FRD38G
PROJECT=DevDeckIOS/DevDeckIOS.xcodeproj/project.pbxproj
BUILD=build/ios
ARCHIVE=$BUILD/DevDeckIOS.xcarchive
VERSION=$(grep -m1 -o 'MARKETING_VERSION = [^;]*' $PROJECT | cut -d' ' -f3)
BUILD_NUMBER=$(grep -m1 -o 'CURRENT_PROJECT_VERSION = [^;]*' $PROJECT | cut -d' ' -f3)
DESTINATION=upload
[[ "${1:-}" == "--no-upload" ]] && DESTINATION=export

HEADING="## $VERSION ($BUILD_NUMBER)"
if ! grep -qxF "$HEADING" CHANGELOG.md; then
  echo "CHANGELOG.md has no \"$HEADING\" entry. Add what changed, then run again." >&2
  exit 1
fi

rm -rf $BUILD
mkdir -p $BUILD

echo "Archiving $VERSION ($BUILD_NUMBER)..."
xcodebuild archive -quiet \
  -workspace DevDeck.xcworkspace -scheme DevDeckIOS -configuration Release \
  -destination 'generic/platform=iOS' -archivePath $ARCHIVE \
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

if [[ $DESTINATION == upload ]]; then
  NEXT=$((BUILD_NUMBER + 1))
  sed -i '' "s/CURRENT_PROJECT_VERSION = $BUILD_NUMBER;/CURRENT_PROJECT_VERSION = $NEXT;/" $PROJECT
  echo "Uploaded $VERSION ($BUILD_NUMBER). The project is now on build $NEXT."
  echo
  echo "What to Test for this build:"
  awk -v h="$HEADING" '$0 == h {on=1; next} on && /^## / {exit} on {print}' CHANGELOG.md
else
  echo "Exported $VERSION ($BUILD_NUMBER) to $BUILD/export without uploading."
fi
