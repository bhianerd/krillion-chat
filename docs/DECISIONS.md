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

**Krillion: read from krillion.io's own share code.** The daily share is "Krillion #146 🦐", then
the score in points on its own line, a blank line, seven tier emoji (🫧 Plankton 10, 🤡 Too Clever 15, 🐟 Schooler 30, 🦑 Rare 60, 🏮 Deep Cut 85, 🌟 One in a Krillion 100, ⬛ miss), and optionally
"https://krillion.io". The bare number is points (the site shows it as −3,750 m). Archive
("Krillion ⟲ #12"), Shuffle and Unlimited shares are ignored because they aren't the daily dive.
The old "375 pts" / "3,750 m" forms still work as a fallback. Krillion's Copy button copies
through a hidden textarea and `execCommand('copy')`, removing it straight away, so the copy
hook now reads the textarea's selection at the moment of the copy instead of a tick later.

**MapTap:** checked against Abs's real share ("www.maptap.gg December 8 / 85💫 68🙂 65😐 80🤗 47😨 /
Final score: 664"): score 664, rounds 85, 68, 65, 80, 47, day "December 8". Parser reused from the MapTap Chat project (~/Desktop/iOS/maptap-chat, the "MapTap Chat"
TestFlight build): the daily share is a host line plus the date ("www.maptap.gg December 7"),
five round scores with emoji, then "Final score: 812" (out of 1000). The day key is the share's
"December 7"; shares without a date (player maps, Best Of) are ignored.

**Kabloom: tolerant, not verified against the live site.** kabloom.io is blocked by the home
network's security filter on the build Mac, and no public copy of its share text could be found.
The parser accepts a share that mentions Kabloom and has "N/7", "N out of 7", or a row of seven
✅/❌-style marks, with an optional "#N" or ISO date as the day. Anything else falls back to
typing the score (0–7). Check this the first time someone shares a real Kabloom result.

## Instructions in the app

**Three steps everywhere.** The home screen shows "1 Play → 2 Share → 3 Send" as doodled chips,
and each game opens with a tip naming that game's own button ("Share your score after round 5"
for MapTap, "Share or Copy under your dive log" for Krillion). When a share is picked up the tip
turns into a bouncing "Got it! 664 points" banner with its own Send button.

## Look: art is original

**Whimsical storybook style, all drawn in code.** Soft pastel washes, bubbles and sparkles
drifting up, wobbly hand-drawn outlines (`WobblyBlob`, `WobblyRect`) and the rounded system font.
Buttons are chunky pills that squish when pressed; mascots bob gently; confetti falls when
everyone has played.

**Three original mascots, made from simple SwiftUI shapes** (`MessagesExtension/Art.swift`): a
pink curled krill with big eyes and antennae (Krillion), a smiling globe (MapTap), and a little
volcano with rosy cheeks and a cloud puff (Kabloom). No logos, colours, fonts or artwork from
the games themselves are used; the games' sites appear only inside the web view.

**A generic icon, so it fits any game we add.** The app and drawer icon is a smiling doodled chat
bubble with a die, a star and sparkles on a pastel wash. No game mascots, so adding a fourth game
doesn't need a new icon. (Build 2 first had the three mascots on it; Abs asked for something generic.)

**Icons are rendered from the same code.** `scripts/make-icons.sh` compiles `Art.swift` for macOS
and draws the app icon and every iMessage icon size, plus sample bubble
cards in `docs/cards/`. The 1024 icons are flattened onto an opaque background (no alpha), as
App Store Connect requires.

## Build

**Version numbers come from project.yml.** The newer XcodeGen writes literal values into the
Info.plists, so `CFBundleVersion`, `CFBundleShortVersionString` and `CFBundlePackageType` are now
set explicitly in `project.yml` (build 2 had first archived as version 1 without this).
`scripts/archive.sh` archives and exports with the App Store Connect API key.

## Testing

**Scripted simulator run, checked from logs, not screenshots.** Debug and Release builds write one
log line per captured share and per sent bubble (`Logger`, subsystem `com.bhianerd.krillionchat`,
category `events`), e.g. `sent title=MapTap · Dec 8 players=Sam:712,Abs:664 waiting=0 winner=Sam
wins MapTap · Dec 8`. The run streams these with `simctl spawn … log stream` and checks them,
while `simctl io recordVideo` records the clip and a few checkpoint screenshots are saved for the PR.
This keeps test runs cheap: nobody has to look at every screen to know it worked. The parsers are
also checked on the Mac against the real share texts above.

## Round emojis (build 3)
- Each player keeps `rounds` (MapTap per-round scores) and `marks`, a compact string of the share's emoji row (MapTap 💫🙂…, Krillion's tier creatures 🫧🤡🐟🦑🏮🌟⬛, Kabloom ✅/❌). Both are optional, so older bubbles still decode.
- The scores screen shows a chip per round; when 2+ players have played, the best score in each round gets a butter highlight.
- The bubble card shows the emoji row under each name once everyone has played (up to 3 rows; more rows would crowd the card). While anyone is still waiting, it shows "• • •" so nothing is spoiled.
- Sample cards: docs/cards/v3-*.png (rendered by scripts/make-icons.sh). Clip: docs/demo-v3.mp4.
- Verified by a scripted simulator run asserted from the `events` log: Abs captured 664 💫🙂😐🤗😨 → sent waiting=1; Sam captured 712 🎯😐🙂🤩😬 → sent waiting=0, "Sam wins MapTap · Dec 8".

## Build 4: drag fix, guesses, weekly club leaderboard
- **Drag collapsing the chat.** Messages reads a downward drag on its sheet as "collapse", and it does that in its own process, so the extension can't stop it (bouncing off, overscroll CSS, a claiming pan gesture and a never-at-top scroll inset all failed in the simulator). Instead the extension notes when a drag starts inside the game page, and if the sheet collapses within 1.5 s of that while a game is open it asks to go back to expanded. The sheet snaps back and the game continues. A drag on the grabber or the Close button still collapses it.
- **Guesses.** MapTap keeps each round's city and distance (km) in the page's `maptap_history`; the share hook sends them with the result and they're stored as `guesses` ("Tokyo~120|Lima~2300", capped at 160 chars). They show on the scores screen only after everyone has played. Krillion saves today's run as `krillion:game:v1` (sometimes behind an account prefix); its `results[]` has each round's answer and points, stored as "dolphin~10|Mars~40" and shown as "Dolphin · +10", "— missed". Kabloom's site can't be reached from this network, so it isn't wired up.
- **Club leaderboard.** No server: each bubble carries this week's finished games (`club`: the week's Monday plus one line per game, "maptap|December 8|Sam|Sam,Abs"), and every device merges what it sees into its own copy for that chat, deduped by game + day. Weeks start Monday 00:00 local time; a new week starts from zero and keeps last week's champion. The board ranks by wins, then fewer games played. Finished bubbles show "🏆 Sam leads the club 3–2".
- Checked by `clubtest` (3 days, a tie, two devices merging twice, week rollover, a late old-week bubble, a 21-game week encoding to ~1.3 KB) and a scripted two-player MapTap run asserted from the `events` log.

## 2026-12-09: Quality gate (scripts/check.sh + GitHub Actions)
scripts/check.sh is the local gate run before every push: XcodeGen (if no project is checked in), simulator build, the scheme's tests when it has a test target, SwiftLint if installed, gitleaks if installed. GitHub Actions only runs a gitleaks secret scan and checks this log exists, on Linux, because the repo is private and macOS runner minutes count 10x against the 2,000 free minutes; the real build stays local.

## Build 6: resends keep the day's scores, Krillion shows what you typed
- Each device keeps its chat's recent games (`GameLog`). A new bubble for the same game and day starts from those scores. A player's first score counts; later ones are ignored.
- A game you've already played today opens its scores instead of the game, with a button to send the bubble again.
- Krillion's "today" follows New York midnight, like the site.
- Krillion chips show `rawAnswer` (typed). The site doesn't save tries it turns down, so the page script notes them as the site answers. Up to 3 per round show crossed out on the scores screen, once everyone has played. They're dropped first if a bubble's link gets too long.
- `scripts/test.sh` runs the logic tests on the Mac without a simulator.

## Build 7 (1.1.0): loading
- "Loaded" means the game's text is on screen. WebKit's own loading flag also waits for ads and trackers, and Krillion's ad scripts sometimes kept it on.
- If nothing shows in 10 seconds, a card offers Try again and Open in Safari. A page iOS shuts down is loaded again.
- From here on: semantic versions, CHANGELOG.md, and a git tag for each uploaded build.

## Build 8 (1.2.0): stamp book
- 16 stamps, worked out on the device from games you send and bubbles you open (`StampBook`). No App Group: the app has no screen outside Messages, so its own storage already lasts through updates.
- Your stamp count and newest stamp travel with your score ("5🎩").
- All-time totals: each bubble carries totals up to the start of the week; this week's games are added on top. Copies from the same week merge by taking the higher count. Starts counting from build 8. A finished bubble from an earlier week no longer counts again.
- Kabloom's question count isn't fixed (it went from seven to eight), so the score carries its own total. 💥 in Kabloom's rows is a miss. Share formats were read from the site's code.

## Build 9 (1.3.0): stickers
- Stickers are our own mascots, drawn in scripts/StickerArt.swift and rendered by make-icons.sh to 408 px PNGs in MessagesExtension/Stickers. They show in Apple's own sticker browser.
- The memes are the stamps: `Stamp` names are the sticker file names, and each sticker has its edition's border and tag drawn in. Version 1.2's stamps with the same rule carry over; the rest are dropped.
- Cortisol spike leaves out Kabloom, where every score is within 5 points. YOLO and Crashed out use 3 wrong Krillion tries. No cap is MapTap 1,000 or every Kabloom question; Krillion has no top score.
- Krillion removes `krillion:game:v1` when a dive ends, before Share. Finished answers are in `krillion:stats:v1` under `history[date].results`, so read both. Kabloom guesses aren't captured.

## Build 10 (1.4.0): guessing games
- Share formats and saved guesses come from each site's own code. Contexto shares a date (month first in English), not a puzzle number, so its home is /en/. Framed copies to the clipboard only.
- Fewer guesses ranks first. A Framed miss is 7 and a Contexto give-up is 1,000 plus the guesses, so they rank last; nobody wins if everyone misses. Contexto hints aren't counted.
- Games unlock by different days played (`Game.unlockDays`), kept with the stamps. Days count from 1.2.0, when plays were first dated. A locked game still opens from a friend's bubble.
- Versions before 1.4 can't open bubbles for the new games.

## Build 11 (1.5.0): Pop Quiz, our own game
- Native SwiftUI, no website: `PopQuiz.swift` makes the quiz, `PopQuizView.swift` plays it. `Game.isNative` skips the web view.
- One subject a day (Mon math, Tue words, Wed science, Thu geography, Fri logic, Sat grammar, Sun mixed). Five classes (Kindergarten, Elementary, Middle School, High School, College) of 3 problems, then 1 PhD bonus.
- Same quiz for everyone with no server: a seeded generator (FNV-1a seed + SplitMix64) built from the day key. A friend's bubble sets the day, so time zones can't split the chat.
- Math, logic and most science/geography are generated from small tables; words and grammar mix tables with a short hand-written bank. The tests check 400 days of quizzes.
- Points: 100–500 per class level (PhD 1,500), plus up to 50% for speed. Extra credit doubles a class with 3/3 and zeroes it on any miss (detention). One hall pass skips a problem and isn't a miss.
- The bubble carries report-card letters as marks ("ABCFA★"), class points as rounds, and every answer as guesses ("7~1|Pluto~0"), revealed once everyone has played. Two people with the same wrong answer get a "great minds" line.
- No cap = straight A's plus the PhD bonus.

## Build 12 (1.5.1): Pop Quiz is the first unlock
- `Game.unlockDays`: Pop Quiz 7, Globle 14, Framed 21, Contexto 28. It opened freely in 1.5.0, so anyone who has played fewer than 7 days sees it lock when they update; a friend's bubble still opens it.
- `make-icons.sh` renders Pop Quiz too, from a Mac copy of its view (scroll views swapped out) and the stand-in model in `scripts/PreviewModel.swift`.

## Build 13 (1.6.0): an edition of meme stamps per newer game
- Abs asked for meme stamps for the newer games. Pop Quiz got a Gen Alpha Edition (9); for Globle, Framed and Contexto Abs picked "more generations": Gen X, Boomer and Old Internet (6 each), continuing the Gen Z and Millennial editions.
- Art is our own: the Pop Quiz pencil, the globe, and two new mascots (a clapperboard and a word bubble). No meme characters or real people.
- These stickers are drawn as SVG in scripts/stickers-1.6.html and rendered by scripts/render-stickers-1.6.js (Playwright), since the cloud can't run the Swift renderer. IconGen skips them.
- Extra credit isn't in the bubble, so Pop Quiz reports it to the stamp book when it's handed in (let him cook, detention).

## Build 14 (1.6.1): reviewer unlock
- Typing the review code as your name opens every game on that device (`StampBook.tryReviewCode`). It's disclosed in the App Store review notes.

## Build 14 (1.6.1), also: one game per puzzle, whether it's named by number or date
- A friend's screenshot (Dec 11) showed Ivan's Krillion bubble as "Dec 11" and Sri's as "#149": a typed score (or a share without a number) is filed under the date, a share under the puzzle number, and `sameGame` compared the strings, so the two never met and neither bubble finished.
- Bubbles now carry `date` (the puzzle's calendar day) next to a numbered `day`. `sameGame` matches on the day string, or on the calendar day when one side is a date. Two different numbers never match. When they join, the number wins (it's what the game shows).
- `GameLog` joins any saved copies of the same puzzle, so a game seen under its date and later under its number becomes one.
- Krillion's `todayKey` uses New York time, like `puzzleDate`, so a typed score late in the evening out west matches.
- Old bubbles without `date` still open; they just can't be matched across number and date.

## Build 14 (1.6.1): ad trackers are blocked
- Krillion, Globle and Framed load ad networks, and most of the sites load Google Analytics. Apple wants its tracking prompt for that, so `TrackerBlock` blocks them instead (WebKit content rules, third-party only). A page doesn't load unless the rules are on.
- Checked in a Mac web view on December 11, 2026: all six sites still load, with no ad hosts left. It's a list of known hosts, so recheck it when a site changes its ads.

## Build 15 (1.6.2): ship with four games
App Store review asks us to confirm we have the rights to third-party content. Krillion, MapTap and Kabloom have OK'd it; Globle, Framed and Contexto haven't been asked yet. Abs chose to hide those three until they answer instead of promising Apple rights we don't have. The code stays; `Game.comingSoon` hides them from home, locks, unlock moments, the stamp book, the sticker drawer and the leaderboard.

## Build 17 (1.7.0): not playing means last place, as a 0
- Abs (Dec 13): "if you don't submit for the game, you get last place. Like it counts as 0."
- A game used to finish only once everyone in the chat had played, so one friend who skipped (or doesn't have the app) left it on "waiting" forever: no winner, nothing on the club board.
- Now a game also finishes when its day is over (`GameState.isOver`: the puzzle's calendar day is before today, in the game's own time zone, so New York for Krillion). Whoever hasn't played is listed last with a 0 ("—" for lower-is-better games like Globle, where 0 would be the best score).
- Their names come from the club board (everyone it has seen play). If there are more candidates than gaps (someone may have left the chat), nobody is guessed and the rows say "Someone".
- On the club board a missed day counts as a game played with no win. It's stored by adding the name to the result's players, so the line keeps its four fields and older versions still read it.
- Old bubbles with no date (before 1.6.1) can't tell their day, so they keep waiting as before.

## Builds from the cloud (GitHub Actions)
- Abs asked to build and submit without their Mac. `.github/workflows/ios.yml` runs on GitHub's `xcode-27` macOS runner: unit tests and a simulator build on every pull request, and on a `v*-build*` tag it archives, signs with the App Store Connect API key (cloud-managed signing, `-allowProvisioningUpdates`) and uploads to TestFlight.
- The key's .p8 lives only in the repo secret `ASC_KEY_P8`. macOS minutes cost 10x on private repos, so the tests only run when Swift or project files change.


## Game drags vs the Messages sheet (1.7.1, build 18)

**Build 4's fix didn't hold.** It added a pass-through pan recognizer and re-expanded the sheet
after a drag collapsed it, so the sheet still visibly moved. Messages' expanded view is a sheet
that follows the first scroll view it finds in the extension, and when that scroll view (the
game's WKWebView) is at its top, a downward drag moves the sheet instead of the page.

**While a game is open, the sheet follows a decoy.** `SheetLock` puts a hidden, untouchable
1x1 `UIScrollView` first in our view tree and names it the content scroll view
(`setContentScrollView`) for both edges, on the extension and the SwiftUI host. This is the
UIKit version of the known workaround (wrap the list in a paging TabView so the sheet tracks
that instead). It also pauses any pan recognizers on our ancestor views while a game is open
and logs what it found (`sheet lock on`), so if the drag still leaks on a phone we can see why.
Other screens (home, scores) keep the normal pull-down-to-shrink. The re-expand fallback stays.

## MapTap Versus (1.8.0, build 19)
- Versus is a 1v1 with no daily puzzle, so it's its own bubble (`vs=` on a maptap.gg/versus link), not a `Game` case: it stays out of the daily log, the "missed the day" zeros, the club table and stamps.
- MapTap names a challenge's opponent; it can't be open to "whoever in the chat". So the invite carries the sender's MapTap nickname and the friend opens `maptap.gg/versus?challenge=<nickname>` (MapTap's own shared-profile link). The friend plays first; the sender then opens `maptap.gg/adventures?gametype=versus&challengeId=<id>` (the URL MapTap's hub launches).
- Scores come from wrapping MapTap's own `versusService.submitChallengeScore` (`VersusScript`): the call goes out untouched, and its reply (both scores, CHALLENGER_WIN/OPPONENT_WIN, tiebreaks) decides the winner. Nicknames come from `window._versusNickname`.
- Versus needs a MapTap account. Sign-in pop-ups (Firebase on jjexperiment-12af6.firebaseapp.com, Apple, Google) now open as a real pop-up web view over the game while in Versus. Google may refuse embedded sign-in; email and Apple don't.

## Who has played so far (1.9.0, build 20)
- Messages gives an app no chat history: it only sees the bubble that was tapped, and bubbles that arrive while it is open. So "who has played" is everything this phone has seen (the tapped bubble, else the game log, which now also takes in bubbles that arrive while the app is open). Nothing is sent to a server; the app stays serverless.
- A friend who opens the app from the drawer without tapping the bubble can't know who played. The game screen says "Nobody's in yet. Friend already played? Tap their bubble" rather than guessing.
- When a game has split into two bubbles, whoever has played and taps the other bubble sees the merged game and gets "Send everyone's scores", which updates that bubble in place with everyone.
- Names only before the end: scores stay hidden until everyone has played.
- Debug builds give each seat (me/Sam/Kim) its own game log, so one simulator behaves like separate phones.
- Guesses show to anyone who has played (Abs, Dec 15), not only once everyone has. Safe because the scores screen only opens for someone who has played; the bubble, which everyone sees, still hides scores and guesses until the end.
- Names (Abs, Dec 15): ask for a name right before the first score goes out, not at install, so it only appears for people who play. A bubble's name for a player replaces the saved one unless it is the unset default "Player", so a rename spreads as friends open newer bubbles and an old bubble can't put "Player" back.

## Dles (1.10.0, build 22)
- One `Game` case, `.dles`, plus a `Dle` (name, address, which way it scores) carried in the bubble. `sameGame`, the game log, the club board (`boardDay`, "Worldle #1234") and stamps all key on the dle too, so two dles on one day never merge. Old bubbles have no dle and are unchanged.
- Which game: the dles list page posts the name of the link tapped (`DlesScript`); the address it leads to is the game. Redirects keep the name; going back to the list puts the game down. No copy of the dles list is bundled (the dles repo is GPL-3), so a link with no text is named from its address.
- Scores: one best-effort reader for any share (`ShareParser.dle`). "n/m" with m up to 8 (or "X/m", or the word guesses/tries) is guesses, fewer wins, X is a miss; "n/m" with points words, a row per question, or m over 8 is right answers; "N points" is points; "in N guesses" is guesses; a grid alone counts its rows. The puzzle number is "#N" or the number just before "n/m" ("Wordle 1,642 4/6"); otherwise the day is the date. Krillion, MapTap, Kabloom, Globle, Framed and Contexto picked from dles use their own readers.
- Any page stays in the app while in Dles (nothing is sent to Safari), since every game lives on its own site.
- App Store: these are 800+ third-party games without their creators' OK (guideline 5.2). Fine for TestFlight; hide `.dles` with `Game.comingSoon` before an App Store build, or ask about it first.

## Tester log (build 24; first planned as 1.9.1, build 21)
- Abs (Dec 15) wanted to see which friend is on which build and phone. Friends join through the public TestFlight link, so App Store Connect shows them as Anonymous and only ties each phone to its current build.
- On first open of this version (new and existing installs alike) a card asks for a first name and says plainly it's so Abs knows who's testing. It's prefilled with the chat name if there is one. Skip is allowed and still logs the build and phone with no name.
- Each open logs: a random install id, a session id, the name, app version, build, hardware model id (e.g. iPhone17,1), iOS version, and whether it's a Debug build. Opens within 10 minutes on the same build count as one session, so the log isn't one row per drawer tap. Nothing else is collected.
- Rows go to an insert-only table: the app's publishable key can add rows but can't read any back, so friends can't see each other's entries. Abs reads it in the Supabase dashboard. Sending is fire-and-forget and never blocks play. `TesterLogSink.endpoint` empty turns it off.
- Store (Dec 15): its own free Supabase project, `daily-doodle` (us-east-2). Abs paused the unused Spark project to free the free-plan slot (paused, not deleted, so it can be restored for up to a year). Table `doodle_tester_log` with RLS: `anon` has INSERT on the app's columns only, no SELECT, UPDATE or DELETE, and can't set `created_at`. View `doodle_testers` shows one row per install (latest name, build, phone, iOS, first and last seen, sessions), leaving out Debug rows. Abs opens it in the dashboard's Table Editor.
- One name, not two (Abs, Dec 16: the tester log ships with build 24, next to the 1.9.0 name prompt). The log follows the "Your name" box: anyone who already has a name never sees the tester card, and a rename later updates the log. A name typed on the tester card also becomes your name on scores, so the send-time question doesn't come up. Only someone who skips the card is asked again when they first send a score, because friends need something better than "Player".
- Ask everyone, and Skip means no (Abs, Dec 16; replaces the two points above on who sees the card and what Skip logs). Every tester sees the card once, prefilled if they have a name, because sending an existing name without saying so wasn't fair to friends. Nothing is sent until they tap Save. Skip sends nothing, then or later, and setting a name afterwards doesn't turn the log on.
- TestFlight only: the code is behind `TESTER_LOG`, off by default, so App Store builds don't contain it and the App Privacy answers stay true. `scripts/archive.sh testflight` turns it on. A TestFlight build must never be submitted to the App Store; make a separate build with plain `scripts/archive.sh`. The tag-triggered GitHub upload also builds without it.

## Debug log (build 25, 1.12.0)
- Abs (Dec 16) wanted free logs to debug with, starting with scores the app couldn't read, and usable for analysis too. No new service: rows go to the same free `daily-doodle` Supabase project as the tester log. Sentry or TelemetryDeck free tiers were the fallback.
- `DebugLog` in TesterLog.swift, behind `TESTER_LOG` like the tester log. Call sites use `Debug.event` / `Debug.error`; App Store builds get empty versions, so the text isn't even built.
- Events: open, play (game), capture (game, score, day), send_score (game, players, waiting, finished), screen (club/stickers/stamps), versus_invite/versus_play/versus_send. Errors: capture_failed (game + the shared/copied text, cut to 1000 characters), load_failed (error domain, code, host), load_stalled, page_killed, tracker_block_failed.
- Consent: same card as the tester log. Events wait in memory (up to 50) while the card is up; Save sends them, Skip throws them away and nothing is noted after. The card's text now lists the debug log, so `TesterLog.consentVersion` is 2: anyone who tapped Save on version 1 sees the card once more; a skip on version 1 stays a skip.
- Sending: batched, 5 s after an event (1 s after an error) and when the app resigns active; fire and forget. 300 rows per phone per day at most, to keep within the free plan.
- Table `doodle_debug_log`: RLS, `anon` can only INSERT the app's columns (no SELECT/UPDATE/DELETE, can't set `created_at`); length checks on every text column. No name column: `install_id` joins to `doodle_tester_log`. Views for the dashboard (not readable with the app's key): `doodle_debug_errors` (errors with the tester's latest name, Debug builds left out) and `doodle_game_usage` (per day and game: opens, scores read, scores missed, bubbles sent, testers).

## Pop Quiz save across chats (build 27, 1.13.1)
- Bug (Abs, Dec 17): a quiz finished in one group chat started over in another, and didn't show on the other chat's leaderboard. Cause: the save and history were keyed by `localParticipantIdentifier`, which Messages makes different in every conversation. The debug log showed it: Pop Quiz sent in a 3-person chat at 15:17 UTC, then a fresh play in a 6-person chat.
- Fix: one save per phone (`QuizSave.owner`, via `AppModel.quizPlayer`); debug seats keep their own. Saves from 1.13.0 are folded in once (`adoptPerChatSaves`): the one furthest along wins, histories merge. Bubbles and the played-so-far strip still use the per-chat id.
- Like Krillion: in a new chat a finished quiz opens on the report card with Hand it in, which adds the score to that chat. Handing in also adds this week's other report cards under your name, so your GPA is the same in every chat.
