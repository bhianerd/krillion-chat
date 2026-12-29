#!/bin/sh
# Draws the app icon, the iMessage icon set and sample bubble cards from the SwiftUI mascot art.
set -e
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
mkdir -p docs/cards
# ScoreCard.swift imports UIKit; compile a macOS copy without it.
sed 's/^import UIKit//; /static func image/,/^    }$/d; s/^    @MainActor$//' MessagesExtension/ScoreCard.swift > "$OUT/ScoreCardMac.swift"
# ImageRenderer can't draw scroll views.
sed 's/^\( *\)ScrollView {/\1VStack {/' MessagesExtension/PopQuizView.swift > "$OUT/PopQuizViewMac.swift"
xcrun swiftc -O -parse-as-library -o "$OUT/icongen" scripts/IconGen.swift scripts/StickerArt.swift MessagesExtension/Art.swift MessagesExtension/GameState.swift MessagesExtension/Club.swift MessagesExtension/Stamps.swift MessagesExtension/StampArt.swift MessagesExtension/AllTimeBoard.swift MessagesExtension/GameTiles.swift "$OUT/ScoreCardMac.swift" MessagesExtension/PopQuiz.swift MessagesExtension/PopQuizBank.swift MessagesExtension/Dles.swift "$OUT/PopQuizViewMac.swift" scripts/PreviewModel.swift
"$OUT/icongen" App/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png "MessagesExtension/Assets.xcassets/iMessage App Icon.stickersiconset" docs/cards
rm -rf "$OUT"
