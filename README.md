# Krillion Chat: play Krillion with friends in iMessage

An iMessage app (it lives in the app drawer above the keyboard) for taking turns on the
[krillion.io](https://krillion.io) daily dive with friends and comparing depths in the chat.

## How it plays

Turn-based, nobody has to be online at the same time:

1. In a chat, open the app drawer, pick **Krillion Chat**, enter your name once and tap **Play today's dive**.
2. Krillion's daily dive opens inside Messages. When you finish, tap Krillion's own **Share** button on
   the results; the app picks up your score and shows **Send 3,750 m to chat**. (If that doesn't work,
   **Done? Send score** lets you type your points.)
3. The bubble goes to the chat: "Krillion #70 · 1 of 3 played, your turn". Scores show as hidden.
4. Each friend taps the bubble, plays the same daily dive, and sends. The same bubble updates.
5. Once everyone in the chat has played, the bubble shows the ranking and who went deepest.
   Anyone who has played can tap the bubble any time to see the scores so far.

Friends without the app (or on a Mac) get a link that opens today's dive in their browser.

## How it works

- No private API calls: krillion.io runs in a `WKWebView`, so the site makes its own requests
  exactly like in Safari.
- The score is read from the text Krillion shares or copies (a small script listens to
  `navigator.share`, `navigator.clipboard.writeText` and copy events). It understands
  "375 pts" and "3,750 m" styles and the "#70" dive number.
- The game (dive number, names, scores) is stored in the bubble's link, so there is no server.
- The extension has its own cookie storage, so you may need to sign in to Krillion once
  inside the app to keep your streak.

## Build it

```sh
brew install xcodegen      # once
cd krillion-chat
xcodegen generate
open KrillionChat.xcodeproj
```

In Xcode, pick your team under Signing & Capabilities for both targets (or set
`DEVELOPMENT_TEAM` in `project.yml`), change the bundle IDs from `com.example.krillionchat`
to your own, then run the **KrillionChat** scheme on an iPhone simulator or your phone.
Xcode opens Messages; the app shows up in the drawer.

## Files

| File | What it does |
| --- | --- |
| `project.yml` | XcodeGen spec: the iMessage app and its Messages extension |
| `MessagesExtension/MessagesViewController.swift` | Messages lifecycle, reading tapped bubbles, sending scores |
| `MessagesExtension/AppModel.swift` | The shared web view, catching the shared score, screens |
| `MessagesExtension/GameState.swift` | The game stored in the bubble, and the share-text score parser |
| `MessagesExtension/RootView.swift` | Drawer home, the dive, the scoreboard |
| `MessagesExtension/ScoreCard.swift` | Draws the bubble picture (hidden scores until everyone's done) |
| `MessagesExtension/KrillionLink.swift` | Builds and reads the bubble's krillion.io link |
| `App/Assets.xcassets` | The drawer icon |

## Before sharing it beyond friends

This is fine for personal use on your own devices. Krillion is someone else's game, so
putting this on the App Store under the Krillion name would need their permission.
