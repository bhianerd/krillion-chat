#!/bin/sh
# Unit tests for the score and answer logic. Runs on the Mac in seconds, no simulator.
set -e
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
xcrun swiftc -D TESTER_LOG -o "$OUT/tests" MessagesExtension/WeeklyPrizes.swift MessagesExtension/CardDeck.swift MessagesExtension/CardPlay.swift Tests/main.swift MessagesExtension/DiveHints.swift MessagesExtension/GameState.swift MessagesExtension/PopQuiz.swift MessagesExtension/PopQuizBank.swift MessagesExtension/GameLog.swift MessagesExtension/GameLink.swift MessagesExtension/Versus.swift MessagesExtension/Stamps.swift MessagesExtension/Club.swift MessagesExtension/Art.swift MessagesExtension/Dles.swift MessagesExtension/TesterLog.swift
"$OUT/tests"

# Every sticker in the drawer exists, is 408 px, see-through and under Apple's 500 KB limit.
N=0
for p in MessagesExtension/Stickers/*.png; do
  f=$(basename "$p" .png)
  [ "$(sips -g pixelWidth -g pixelHeight -g hasAlpha "$p" | awk 'NR>1{printf "%s ", $2}')" = "408 408 yes " ] || { echo "FAIL sticker $f has the wrong size"; exit 1; }
  [ "$(stat -f %z "$p")" -lt 500000 ] || { echo "FAIL sticker $f is too big"; exit 1; }
  N=$((N+1))
done
echo "ok   $N stickers"
