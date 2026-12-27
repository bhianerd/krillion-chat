# Daily Doodle Club: play daily games with friends in iMessage

An iMessage app (it lives in the app drawer above the keyboard) for taking turns on three daily
web games with friends and comparing scores in the chat:

| Game | Site | Score |
| --- | --- | --- |
| Krillion | [krillion.io](https://krillion.io) | depth in metres (higher wins) |
| MapTap | [maptap.gg](https://maptap.gg) | points out of 1000 (higher wins) |
| Kabloom | [kabloom.io](https://kabloom.io) | correct answers (higher wins) |

(Formerly "Krillion Chat". Same app and bundle IDs, so TestFlight testers get it as an update.)

[Watch the demo (all three games, two players)](docs/demo-v2.mp4)

## How it plays

Turn-based, nobody has to be online at the same time:

1. In a chat, open the app drawer, pick **Daily Doodle Club**, enter your name once and pick today's game.
2. The game's own site opens inside Messages, with a tip naming that game's share button. When you
   finish, tap the game's own **Share** or **Copy**; the app says **Got it! 664 points** and shows
   **Send** (or **Enter score** lets you type it).
3. A bubble goes to the chat with the game's mascot: your name with a tick, hidden scores (• • •)
   and a "waiting…" bubble for each friend who hasn't played.
4. Each friend taps the bubble, plays the same game and sends. The same bubble updates in place.
5. Once everyone has played, the bubble ranks everyone and crowns the winner, with confetti in the app.

Friends without the app (or on a Mac) get a link that opens the game in their browser.

## Card packs

Win the weekly crown in a chat to earn a card pack, and every phone gets one free pack in the first
chat it opens. Choose a remote pack (Daydream Dispatch, Pixel Pals) or an in-person pack (Sketchbook
Social, Inkstorm), tap it to see five cards, and keep two. A pack that's open but not kept shows the
same five when you come back. Each card is a favor or plan a friend owes you: pick the friend, the card
goes to the chat, and they tap "I did it". The words live in `Tools/cards.json` (`Tools/make_deck.py`
turns them into `CardDeck.swift`) and the pictures come from `Tools/card_scenes.py` and
`Tools/render_cards.js`. Pack wrappers are built by `Tools/pack_wrappers.py`. `scripts/playthrough.sh` walks the
packs on a simulator and saves each screen.

## How it works

- No private API calls: each game runs in a `WKWebView`, exactly like in Safari. Only the current
  game's own site stays in the app; other links open in Safari.
- Scores are read from the text each game shares or copies (a script listens to `navigator.share`,
  `navigator.clipboard.writeText` and copy events), with one parser per game.
- The game (which game, day, names, scores) is stored in the bubble's link, so there is no server.
  Old Krillion Chat bubbles still open.
- All art (three mascots, the generic chat-bubble icon, the bubble card) is original and drawn in SwiftUI.
- Screenshots of a scripted run are in [docs/screens](docs/screens).
- Debug builds only: **play as Sam** and **Fake share** let one simulator play both sides.

See [docs/DECISIONS.md](docs/DECISIONS.md) for why it's built this way.

## Build it

```sh
brew install xcodegen      # once
xcodegen generate          # then restore the shared scheme: git checkout -- KrillionChat.xcodeproj/xcshareddata
open KrillionChat.xcodeproj
scripts/make-icons.sh      # redraw icons and sample bubble cards after changing Art.swift
scripts/archive.sh         # Release archive + App Store Connect .ipa (needs the API key)
```

## Files

| File | What it does |
| --- | --- |
| `MessagesExtension/GameState.swift` | The games and their rules, the game stored in the bubble, the share-text parsers |
| `MessagesExtension/GameLink.swift` | Builds and reads the bubble's link |
| `MessagesExtension/AppModel.swift` | The shared web view, catching shared scores, screens |
| `MessagesExtension/MessagesViewController.swift` | Messages lifecycle, reading tapped bubbles, sending scores |
| `MessagesExtension/RootView.swift` | Game picker, playing, scoreboard |
| `MessagesExtension/ScoreCard.swift` | Draws the bubble picture |
| `MessagesExtension/Art.swift` | Palette, wobbly shapes, mascots, icon art |
| `scripts/` | Icon generator and archive script |

## Before sharing it beyond friends

Krillion, MapTap and Kabloom are other people's games. This is fine among friends on TestFlight;
putting it on the App Store would need their permission.
