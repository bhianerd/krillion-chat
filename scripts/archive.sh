#!/bin/bash
# Archives a Release build and exports an App Store Connect .ipa with the App Store Connect API key.
set -euo pipefail
cd "$(dirname "$0")/.."
KEY=(-allowProvisioningUpdates
     -authenticationKeyPath "$HOME/.appstoreconnect/private_keys/AuthKey_HV4UQFXG9B.p8"
     -authenticationKeyID HV4UQFXG9B
     -authenticationKeyIssuerID 38d878b7-29d1-4866-9940-4441223e9f96)
rm -rf build/KrillionChat.xcarchive build/export
xcodebuild -project KrillionChat.xcodeproj -scheme KrillionChat -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/KrillionChat.xcarchive "${KEY[@]}" archive | grep -E "error:|ARCHIVE"
xcodebuild -exportArchive -archivePath build/KrillionChat.xcarchive -exportOptionsPlist build/ExportOptions.plist \
  -exportPath build/export "${KEY[@]}" | grep -E "error|EXPORT"
