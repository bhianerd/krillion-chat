#!/bin/bash
# Films the how-to footage on an iPhone simulator. Run on a throwaway checkout: it edits the app
# sources first (no debug buttons on screen, the tester log goes nowhere, and a sample MapTap
# result is shared 45 seconds after the game opens, standing in for a finished game).
set -uo pipefail
cd "$(dirname "$0")/../.."
[ "${CI:-}" = true ] || { echo "This edits the sources; run it in CI or a scratch copy with CI=true."; exit 1; }
W=$PWD/build/howto; rm -rf "$W"; mkdir -p "$W"
python3 - <<'PY' || exit 1
import re
def edit(path, pairs):
    s = open(path).read()
    for a, b in pairs:
        assert s.count(a) == 1, (path, a, s.count(a))
        s = s.replace(a, b)
    open(path, "w").write(s)
edit("MessagesExtension/RootView.swift", [
    ('#if DEBUG\n            Picker(', '#if HOWTO_NEVER\n            Picker('),
    ('#if DEBUG\n                Button(versus ?', '#if HOWTO_NEVER\n                Button(versus ?')])
s = open("MessagesExtension/TesterLog.swift").read()
s, n = re.subn(r'static let endpoint = "https://[^"]+"', 'static let endpoint = ""', s)
assert n == 2, n
open("MessagesExtension/TesterLog.swift", "w").write(s)
edit("MessagesExtension/AppModel.swift", [
    ("if webView.url.map(game.isOwn) != true || wasVersus || loadFailed || loadStalled { reload() }\n        requestStyle(.expanded)\n",
     "if webView.url.map(game.isOwn) != true || wasVersus || loadFailed || loadStalled { reload() }\n        requestStyle(.expanded)\n"
     "        DispatchQueue.main.asyncAfter(deadline: .now() + 45) { [weak self] in self?.debugFakeShare() }\n")])
# One phone plays both people, so a tapped card always shows the friend's side.
edit("MessagesExtension/CardViews.swift", [("let mine = play.isMine(model.localID)", "let mine = false")])
PY
command -v xcodegen >/dev/null || brew install -q xcodegen
command -v ffmpeg >/dev/null || brew install -q ffmpeg
(cd Tools/HowTo && xcodegen generate -q) || exit 2
xcodebuild -project KrillionChat.xcodeproj -scheme KrillionChat -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/dd TESTER_LOG_FLAG=TESTER_LOG CODE_SIGN_IDENTITY=- -quiet build || exit 2
RT=$(xcrun simctl list runtimes available -j | python3 -c '
import json, re, sys
# The newest iOS whose id is a plain version (a suffixed one is a beta or an extra copy), else the newest.
ids = [r["identifier"] for r in json.load(sys.stdin)["runtimes"] if ".iOS-" in r["identifier"]]
num = lambda i: [int(x) for x in re.findall(r"\d+", i.split(".iOS-")[1])[:2]]
plain = [i for i in ids if re.search(r"\.iOS-\d+-\d+$", i)]
print(max(plain or ids, key=num))')
echo "Runtime $RT"
U=$(xcrun simctl create "Doodle HowTo" "iPhone 17" "$RT") || exit 2
xcodebuild build-for-testing -project Tools/HowTo/HowTo.xcodeproj -scheme HowTo -destination "id=$U" -derivedDataPath build/dd-tests -quiet || exit 2
xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" -b >/dev/null
xcrun simctl install "$U" build/dd/Build/Products/Debug-iphonesimulator/KrillionChat.app || exit 3
xcrun simctl status_bar "$U" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
run_test() {
  TEST_RUNNER_HOWTO_OUT=$W xcodebuild test-without-building -project Tools/HowTo/HowTo.xcodeproj -scheme HowTo -destination "id=$U" \
    -derivedDataPath build/dd-tests -collect-test-diagnostics never -only-testing:"HowToTests/HowToTests/$1" > "$W/test.log" 2>&1
}
# The first test on a cold simulator can stall while it starts, so warm it up off camera.
for try in 1 2 3 4; do run_test testWarmUp && break; echo "warm-up $try failed"; sleep 20; done
rm -f "$W"/taps.jsonl "$W"/*.png
xcrun simctl io "$U" recordVideo --codec h264 --force "$W/run.mov" 2>"$W/rec.txt" & REC=$!
until grep -q "Recording started" "$W/rec.txt"; do sleep 0.05; done
python3 -c 'import time; print(time.time())' > "$W/start.txt"
run_test "${HOWTO_TEST:-testFirstMinutes}"
RESULT=$?
kill -INT $REC; wait $REC
grep -E "error:|passed \(|failed \(" "$W/test.log" | cut -c1-300 | head
xcrun simctl spawn "$U" log show --last 45m --style compact --predicate 'eventMessage CONTAINS "card picture" OR eventMessage CONTAINS "card send"' > "$W/card.log" 2>&1
xcrun simctl shutdown "$U"
exit $RESULT
