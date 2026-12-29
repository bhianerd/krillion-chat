#!/bin/bash
# Archives a Release build and exports an App Store Connect .ipa with the App Store Connect API key.
# scripts/archive.sh             App Store build: no tester log
# scripts/archive.sh testflight  TestFlight build: asks who's testing. Never submit this one to the App Store.
set -euo pipefail
case "${1:-}" in
  "") FLAG="" ;;
  testflight) FLAG="TESTER_LOG" ;;
  *) echo "usage: $0 [testflight]"; exit 1 ;;
esac
cd "$(dirname "$0")/.."
KEY=(-allowProvisioningUpdates
     -authenticationKeyPath "$HOME/.appstoreconnect/private_keys/AuthKey_HV4UQFXG9B.p8"
     -authenticationKeyID HV4UQFXG9B
     -authenticationKeyIssuerID 38d878b7-29d1-4866-9940-4441223e9f96)
rm -rf build/KrillionChat.xcarchive build/export
xcodebuild -project KrillionChat.xcodeproj -scheme KrillionChat -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/KrillionChat.xcarchive "${KEY[@]}" TESTER_LOG_FLAG="$FLAG" archive | grep -E "error:|ARCHIVE"
xcodebuild -exportArchive -archivePath build/KrillionChat.xcarchive -exportOptionsPlist build/ExportOptions.plist \
  -exportPath build/export "${KEY[@]}" | grep -E "error|EXPORT"
