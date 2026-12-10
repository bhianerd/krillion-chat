#!/bin/sh
# Unit tests for the score and answer logic. Runs on the Mac in seconds, no simulator.
set -e
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
xcrun swiftc -o "$OUT/tests" Tests/main.swift MessagesExtension/GameState.swift MessagesExtension/GameLog.swift MessagesExtension/GameLink.swift MessagesExtension/Stamps.swift MessagesExtension/Club.swift MessagesExtension/Art.swift
"$OUT/tests"

# Every sticker in the drawer exists, is 408 px, see-through and under Apple's 500 KB limit.
N=0
for f in $(sed -n 's/.*static let pack//; /("[a-zA-Z]*", "/p' MessagesExtension/StickerDrawer.swift | grep -oE '\("[a-zA-Z]+"' | tr -d '("'); do
  p="MessagesExtension/Stickers/$f.png"
  [ -f "$p" ] || { echo "FAIL sticker $f is missing"; exit 1; }
  [ "$(sips -g pixelWidth -g pixelHeight -g hasAlpha "$p" | awk 'NR>1{printf "%s ", $2}')" = "408 408 yes " ] || { echo "FAIL sticker $f has the wrong size"; exit 1; }
  [ "$(stat -f %z "$p")" -lt 500000 ] || { echo "FAIL sticker $f is too big"; exit 1; }
  N=$((N+1))
done
echo "ok   $N stickers"
