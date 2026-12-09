# Decisions

Why Daily Doodle Club (formerly Krillion Chat) is built the way it is. Newest entries go at the bottom of each section.

## Hub design (build 2, December 2026)

**One iMessage app for three daily games.** The drawer now offers Krillion (krillion.io), MapTap
(maptap.gg) and Kabloom (kabloom.io) as a "pick today's game" grid of three big cards. Each game
keeps the same turn-based model as build 1: play, send a bubble with hidden scores, friends take
their turn on the same bubble, and the winner is revealed once everyone has played.

**Renamed to Daily Doodle Club, bundle IDs unchanged.** Abs picked the name. It shows as the
app and drawer name (`CFBundleDisplayName`) and on every bubble. The bundle IDs stay
`com.bhianerd.krillionchat(.messages)` so existing TestFlight testers get build 2 as an update
of the same app.

**`GameState` gained a `game` field.** The bubble's JSON is now `{v: 2, game, day, players}`.
Decoding treats a missing `game` as Krillion, so build 1's `?kc=` bubbles still open as Krillion
games. The link's host is the game's own site, so friends without the app land on the right game.

**One rule set per game.** Each `Game` declares its site, its unit ("4,200 m", "812 pts", "5/7"),
whether higher is better (all three are, today), its maximum for typed-in scores and its day key.
Ranking, winner lines and the bubble all read these, so a fourth game is one more `case`.

**One shared web view, limited to the current game's host.** Switching games loads the new
game's home page in the same `WKWebView`. Links to any other host open in Safari, as before.
If the site can't be reached, the page shows a friendly "Couldn't reach …" card with Try again,
instead of leaving the previous game's page on screen.

**Debug-only helpers.** Debug builds have "play as Sam" and "Fake share" so one simulator can
play both sides of a chat for every game. Neither exists in Release (TestFlight) builds.

## Score parsers

**Still hook each game's own Share / Copy.** The injected script wraps `navigator.share`,
`navigator.clipboard.writeText` and copy events, as in build 1. A result share for any of the
three games (it mentions Krillion, Kabloom or MapTap's "Final score") skips the iOS share sheet,
so the sheet doesn't cover the Send button. The manual "Enter score" fallback stays for every game.

**Krillion:** unchanged: "375 pts" or "3,750 m" (1 point = 10 m) and the "#70" dive number.

**MapTap:** reused from the MapTap Chat project (~/Desktop/iOS/maptap-chat, the "MapTap Chat"
TestFlight build): the daily share is a host line plus the date ("www.maptap.gg December 7"),
five round scores with emoji, then "Final score: 812" (out of 1000). The day key is the share's
"December 7"; shares without a date (player maps, Best Of) are ignored.

**Kabloom: tolerant, not verified against the live site.** kabloom.io is blocked by the home
network's security filter on the build Mac, and no public copy of its share text could be found.
The parser accepts a share that mentions Kabloom and has "N/7", "N out of 7", or a row of seven
✅/❌-style marks, with an optional "#N" or ISO date as the day. Anything else falls back to
typing the score (0–7). Check this the first time someone shares a real Kabloom result.

## Look: art is original

**Whimsical storybook style, all drawn in code.** Soft pastel washes, bubbles and sparkles
drifting up, wobbly hand-drawn outlines (`WobblyBlob`, `WobblyRect`) and the rounded system font.
Buttons are chunky pills that squish when pressed; mascots bob gently; confetti falls when
everyone has played.

**Three original mascots, made from simple SwiftUI shapes** (`MessagesExtension/Art.swift`): a
pink curled krill with big eyes and antennae (Krillion), a smiling globe (MapTap), and a little
volcano with rosy cheeks and a cloud puff (Kabloom). No logos, colours, fonts or artwork from
the games themselves are used; the games' sites appear only inside the web view.

**Icons are rendered from the same code.** `scripts/make-icons.sh` compiles `Art.swift` for macOS
and draws the app icon and every iMessage icon size (the trio of mascots), plus sample bubble
cards in `docs/cards/`. The 1024 icons are flattened onto an opaque background (no alpha), as
App Store Connect requires.

## Build

**Version numbers come from project.yml.** The newer XcodeGen writes literal values into the
Info.plists, so `CFBundleVersion`, `CFBundleShortVersionString` and `CFBundlePackageType` are now
set explicitly in `project.yml` (build 2 had first archived as version 1 without this).
`scripts/archive.sh` archives and exports with the App Store Connect API key.
