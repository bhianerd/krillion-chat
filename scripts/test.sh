#!/bin/sh
# Unit tests for the score and answer logic. Runs on the Mac in seconds, no simulator.
set -e
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
xcrun swiftc -o "$OUT/tests" Tests/main.swift MessagesExtension/GameState.swift MessagesExtension/GameLog.swift MessagesExtension/GameLink.swift MessagesExtension/Stamps.swift MessagesExtension/Club.swift MessagesExtension/Art.swift
"$OUT/tests"
