#!/bin/zsh
# Builds, signs with Developer ID, notarizes and packages the Mac app as
# build/DevDeck.dmg, ready to attach to a GitHub Release.
#
# One-time setup: store notary credentials in your Keychain with
#   xcrun notarytool store-credentials devdeck-notary --apple-id <you> --team-id 4DY2FRD38G
# (it asks for an app-specific password from account.apple.com).
#
# Usage: scripts/release-mac.sh [--skip-notarize]
set -euo pipefail
cd "${0:A:h}/.."

TEAM_ID=4DY2FRD38G
PROFILE=devdeck-notary
BUILD=build/mac
ARCHIVE=$BUILD/DevDeckMac.xcarchive
EXPORT=$BUILD/export
DMG=build/DevDeck.dmg

rm -rf $BUILD $DMG
mkdir -p $BUILD

echo "Archiving..."
xcodebuild archive -quiet \
  -workspace DevDeck.xcworkspace -scheme DevDeckMac -configuration Release \
  -destination 'generic/platform=macOS' -archivePath $ARCHIVE \
  -allowProvisioningUpdates

cat > $BUILD/ExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>developer-id</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM_ID</string>
</dict>
</plist>
PLIST

echo "Exporting with Developer ID..."
xcodebuild -exportArchive -quiet -archivePath $ARCHIVE \
  -exportOptionsPlist $BUILD/ExportOptions.plist -exportPath $EXPORT \
  -allowProvisioningUpdates

echo "Packaging..."
STAGE=$BUILD/dmg
mkdir -p $STAGE
ditto $EXPORT/DevDeckMac.app $STAGE/DevDeck.app
ln -s /Applications $STAGE/Applications
hdiutil create -quiet -volname DevDeck -srcfolder $STAGE -fs HFS+ -format UDZO $DMG
codesign --sign "Developer ID Application" --timestamp $DMG

if [[ "${1:-}" == "--skip-notarize" ]]; then
  echo "Skipped notarization. Not for release: $DMG"
  exit 0
fi

echo "Notarizing (a few minutes)..."
xcrun notarytool submit $DMG --keychain-profile $PROFILE --wait
xcrun stapler staple $DMG
spctl --assess --type open --context context:primary-signature -v $DMG

echo "Done: $DMG"
