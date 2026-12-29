#!/bin/bash
# Build a throwaway simulator app from the extension sources plus Tools/Playthrough, walk the
# home screen and the card packs on an iPhone simulator, and copy each screen to build/playthrough.
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/Playthrough.app
BUNDLE=com.bhianerd.krillionchat.playthrough
rm -rf "$APP" build/playthrough && mkdir -p "$APP" build/playthrough
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
xcrun actool MessagesExtension/Assets.xcassets --compile "$APP" --platform iphonesimulator \
  --minimum-deployment-target 17.0 --target-device iphone \
  --output-partial-info-plist build/playthrough-assets.plist >/dev/null
xcrun swiftc -parse-as-library -sdk "$SDK" -target "$ARCH-apple-ios17.0-simulator" -Onone \
  MessagesExtension/*.swift Tools/Playthrough/main.swift -o "$APP/Playthrough"
cp MessagesExtension/PrizeMotion/*.gif "$APP/"
[ -d MessagesExtension/Stickers ] && cp MessagesExtension/Stickers/*.png "$APP/" 2>/dev/null || true
cat > "$APP/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$BUNDLE</string>
<key>CFBundleExecutable</key><string>Playthrough</string>
<key>CFBundleName</key><string>Playthrough</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>MinimumOSVersion</key><string>17.0</string>
<key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>
<key>UIDeviceFamily</key><array><integer>1</integer></array>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
  <key>UISceneConfigurations</key><dict>
    <key>UIWindowSceneSessionRoleApplication</key><array><dict>
      <key>UISceneConfigurationName</key><string>Default</string>
      <key>UISceneDelegateClassName</key><string>PlaythroughScene</string>
    </dict></array>
  </dict>
</dict>
</dict></plist>
PLIST
codesign --force --sign - "$APP" >/dev/null
UDID=$(xcrun simctl list devices available -j | python3 -c '
import json,re,sys
d=json.load(sys.stdin)["devices"]
def ver(k):
    m=re.search(r"iOS-(\d+)-(\d+)",k)
    return (int(m.group(1)),int(m.group(2))) if m else None
ios=sorted((k for k in d if ver(k)),key=ver)
for k in reversed(ios):
    for dev in d[k]:
        if dev["name"].startswith("iPhone"):
            print(dev["udid"]); sys.exit()')
echo "Simulator $UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl install "$UDID" "$APP"
DATA=$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)
# A reused simulator keeps the last run's result; clear it so a failed launch can't pass.
rm -f "$DATA/Documents/playthrough/result.txt"
set +e
xcrun simctl launch --console-pty --terminate-running-process "$UDID" "$BUNDLE"
set -e
for i in $(seq 1 90); do test -f "$DATA/Documents/playthrough/result.txt" && break; sleep 2; done
if [ ! -f "$DATA/Documents/playthrough/result.txt" ]; then
  echo "The playthrough didn't finish. Its last steps and any crash report:"
  cat "$DATA/Documents/playthrough-steps.txt" 2>/dev/null | tail -20 || true
  report=$(ls -t ~/Library/Logs/DiagnosticReports/Playthrough* 2>/dev/null | head -1 || true)
  [ -n "$report" ] && python3 - "$report" <<'PY' || true
import json, sys
text = open(sys.argv[1]).read()
body = json.loads(text[text.index("\n") + 1:])
print("exception:", body.get("exception"), body.get("termination", {}).get("indicator"))
images = body.get("usedImages", [])
for t in body.get("threads", []):
    if not t.get("triggered"):
        continue
    for f in t.get("frames", [])[:40]:
        image = images[f["imageIndex"]].get("name", "?") if f.get("imageIndex", -1) < len(images) else "?"
        print("  %s  %s  %s:%s" % (image, f.get("symbol", hex(f.get("imageOffset", 0))), f.get("sourceFile", ""), f.get("sourceLine", "")))
PY
  xcrun simctl spawn "$UDID" log show --last 10m --style compact --predicate 'process == "Playthrough"' 2>/dev/null | tail -40 || true
fi
cp -R "$DATA/Documents/playthrough/." build/playthrough/
cat build/playthrough/result.txt
grep -qx PASS build/playthrough/result.txt
