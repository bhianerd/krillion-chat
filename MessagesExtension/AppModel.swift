import Foundation
import Messages
import WebKit
import os

/// Plain-text events the scripted simulator test reads back (no screenshots needed).
let testLog = Logger(subsystem: "com.bhianerd.krillionchat", category: "events")

/// Shared state between the Messages controller and the SwiftUI views.
@MainActor
final class AppModel: NSObject, ObservableObject {
    enum Screen { case home, playing, scores, club, stamps, stickers, versus, card }

    @Published var presentationStyle: MSMessagesAppPresentationStyle = .compact
    @Published var screen: Screen = .home
    /// How far the keyboard reaches up over the app (0 when it's down). The game page stops above it.
    @Published var keyboardOverlap: CGFloat = 0
    @Published var isLoading = false
    /// Set when the game's site can't be reached, so the page shows a friendly retry card.
    @Published var loadFailed = false
    /// Set when the game still isn't on screen after a while.
    @Published var loadStalled = false
    private var pageReady = false
    private var watchdog: Task<Void, Never>?

    /// The game in the bubble that was tapped, if any.
    @Published var game: GameState?
    /// A friend's bubble for a game that's coming soon.
    @Published var comingSoon: Game?
    /// The game being played right now (the site loaded in the web view).
    @Published var current: Game = .krillion
    /// Dles: the game picked from the list, once one is open (nil while choosing).
    @Published var dle: Dle?
    /// The name of the link just tapped on the dles list, for the game it opens.
    private var pendingDle: (name: String, url: URL)?
    private var dlePickedAt: Date?

    /// "Worldle" while playing it from the dles list, otherwise the game's own name.
    var playingName: String { current == .dles ? dle?.n ?? Game.dles.name : current.name }
    var playingHost: String { current == .dles ? dle?.host ?? Dle.directoryHost : current.host }
    /// Where the game opens: for dles, the picked game (or the list).
    var playingURL: URL { versusMode ? versusURL : current == .dles ? dle?.url ?? Dle.directory : current.home }

    /// Back to the dles list to pick another game.
    func pickAnotherDle() {
        dle = nil
        captured = nil
        reload()
    }
    /// This device's id in the current chat, and how many people are in it (including you).
    @Published var deviceID = ""
    @Published var chatSize = 2
    /// This chat's weekly leaderboard on this device.
    @Published var club: ClubStore.Saved?
    var clubStore: ClubStore?
    /// The key of this chat's recent games on this device.
    var logKey: String?
    /// This chat's recent games on this device.
    var gameLog: GameLog? {
        guard let logKey else { return nil }
        #if DEBUG
        // Each debug seat keeps its own copy, like a separate phone: it only knows the bubbles it opened.
        if debugFriend { return GameLog(chatKey: logKey + ".seat\(debugSeat)") }
        #endif
        return GameLog(chatKey: logKey)
    }
    let stampBook = StampBook()
    /// Stamps just earned, waiting for their moment on screen.
    @Published var newStamps: [Stamp] = []
    /// Games just unlocked, waiting for theirs.
    @Published var newGames: [Game] = []
    /// The scores on screen came from this device rather than a tapped bubble, so offer to send them again.
    @Published var canResend = false
    /// How many players the tapped bubble is missing that this phone knows about (a game split across two bubbles).
    @Published var bubbleMissing = 0

    // MARK: MapTap Versus

    /// The Versus match in the bubble that was tapped, if any.
    @Published var versus: VersusMatch?
    /// Playing MapTap Versus (the MapTap site, but its 1v1 pages) rather than the daily MapTap.
    @Published var versusMode = false
    /// A Versus score MapTap just took in, waiting to be sent to the chat.
    @Published var versusPlay: VersusPlay?
    /// Your MapTap nickname, read from MapTap once you're signed in (or typed in).
    @Published var maptapName: String = UserDefaults.standard.string(forKey: "kc.maptapName") ?? "" {
        didSet { UserDefaults.standard.set(maptapName, forKey: "kc.maptapName") }
    }
    // MARK: Tester log (TestFlight builds only)

    /// Show the one-time "who's testing?" card. Always false in App Store builds.
    @Published var askTesterName = false

    #if TESTER_LOG
    @Published var diveRound = -1
    lazy var canHint = DiveHints.allowed(tester.installID)
    let tester = TesterLog(defaults: .standard)

    /// Called each time the app opens in a chat.
    func appOpened() {
        Debug.event("open", presentationStyle == .expanded ? "expanded" : "compact")
        if tester.needsName {
            askTesterName = true
        } else {
            logOpen(force: false)
        }
    }

    /// The answer to the "who's testing?" card (nil when skipped: nothing is sent).
    func answerTester(_ name: String?) {
        tester.answer(name)
        // A skip throws away what was noted while the card was up; a yes sends it.
        Debug.flush()
        // The same name goes on your scores, so the send-time name question doesn't come up again.
        if let first = tester.name { self.name = String(first.prefix(20)) }
        askTesterName = false
        logOpen(force: true)
    }

    private func logOpen(force: Bool) {
        #if DEBUG
        let debug = true
        #else
        let debug = false
        #endif
        guard let entry = tester.entryForOpen(version: TesterLog.appVersion, build: TesterLog.appBuild,
                                              device: TesterLog.deviceModel, os: TesterLog.osVersion,
                                              debug: debug, force: force) else { return }
        TesterLogSink.send(entry) { status in
            testLog.notice("tester log sent build=\(entry.build, privacy: .public) device=\(entry.device_model, privacy: .public) status=\(status.map(String.init) ?? "off", privacy: .public)")
        }
    }
    #endif

    /// A sign-in window MapTap opened (Sign in with Apple / Google), shown over the game.
    @Published var popup: WKWebView?
    var sendVersus: (VersusMatch) -> Void = { _ in }

    var myMapTapName: String? {
        #if DEBUG
        if debugFriend { return Self.debugFriendNames[debugSeat].lowercased() + "_maps" }
        #endif
        let n = maptapName.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? nil : n
    }

    var versusMe: VersusMatch.Side { .init(id: localID, name: displayName, mt: myMapTapName) }

    /// Opens Versus: the tapped match where it's your turn, otherwise MapTap's Versus page.
    func playVersus() {
        versusMode = true
        current = .maptap
        screen = .playing
        reload()
        requestStyle(.expanded)
    }

    /// Where Versus should open right now.
    var versusURL: URL { versus.map { $0.playURL(for: localID) } ?? VersusMatch.hub }

    func showVersus(_ match: VersusMatch) {
        canResend = false
        comingSoon = nil
        game = nil
        captured = nil
        versus = match
        versusPlay = nil
        screen = .versus
    }

    /// "Challenge the chat": a bubble with your MapTap name, so a friend can start the match against you.
    func sendVersusInvite() {
        guard myMapTapName != nil else { return }
        Debug.event("versus_invite", game: "maptap_versus")
        sendVersus(VersusMatch(sides: [versusMe]))
    }

    /// Sends the score MapTap just took in, on the tapped match when it's the same one.
    func sendVersusPlay() {
        guard let play = versusPlay else { return }
        if let me = play.me, maptapName.isEmpty { maptapName = me }
        let base = versus.flatMap { $0.challenge == nil || $0.challenge == play.challenge ? $0 : nil }
            ?? VersusMatch(sides: [])
        versusPlay = nil
        sendVersus(base.adding(play, me: versusMe))
    }

    fileprivate func receivedVersus(_ body: [String: Any]) {
        if body["versus"] as? String == "me", let nick = body["me"] as? String, !nick.isEmpty {
            #if DEBUG
            if debugFriend { return }
            #endif
            if maptapName != nick { maptapName = nick }
            testLog.notice("versus nickname=\(nick, privacy: .public)")
            return
        }
        guard let play = VersusPlay(body) else { return }
        versusPlay = play
        Debug.event("versus_play", game: "maptap_versus", "score=\(play.score)")
        testLog.notice("versus played challenge=\(play.challenge, privacy: .public) score=\(play.score, privacy: .public) their=\(play.theirScore.map(String.init) ?? "-", privacy: .public) outcome=\(String(describing: play.outcome), privacy: .public)")
    }

    /// Today's Pop Quiz, while it's being played (our own game, no website).
    @Published var quiz: QuizSession?

    /// The score the game shared or copied at the end of a round, waiting to be sent.
    @Published var captured: Capture?

    @Published var name: String = UserDefaults.standard.string(forKey: "kc.name") ?? "" {
        didSet {
            if stampBook.tryReviewCode(name) {
                Task { @MainActor in self.name = "" }
                return
            }
            UserDefaults.standard.set(name, forKey: "kc.name")
            #if TESTER_LOG
            tester.follow(chatName: name)
            #endif
        }
    }

    #if DEBUG
    /// Debug only: act as another person in the chat (0 = you, 1 = Sam, 2 = Kim), so one simulator can play every seat.
    @Published var debugSeat = 0 {
        didSet { captured = nil }
    }
    var debugFriend: Bool { debugSeat != 0 }
    /// Debug only: count the chat as three people (the simulator only has one-to-one chats).
    @Published var debugThreeInChat = UserDefaults.standard.bool(forKey: "kc.debugThreeInChat") {
        didSet {
            UserDefaults.standard.set(debugThreeInChat, forKey: "kc.debugThreeInChat")
            if debugThreeInChat { chatSize = max(chatSize, 3) } else if chatSize == 3 { chatSize = 2 }
        }
    }
    static let debugFriendIDs = ["", "00000000-0000-0000-0000-00000000F00D", "00000000-0000-0000-0000-000000000C1D"]
    static let debugFriendNames = ["", "Sam", "Kim"]
    #endif

    /// The card in the bubble that was tapped, if any.
    @Published var cardPlay: CardPlay?
    /// Sends a card, or an update to one. The number is a card of yours this uses up.
    var sendCard: (CardPlay, Int?) -> Void = { _, _ in }

    func showCard(_ play: CardPlay) {
        canResend = false
        comingSoon = nil
        game = nil
        versus = nil
        captured = nil
        cardPlay = play
        screen = .card
    }

    /// Plays a card from the collection on a friend.
    func playCard(_ id: Int, on friend: String) {
        sendCard(CardPlay(card: id, by: localID, name: displayName, to: friend), id)
    }

    /// Everyone else on this chat's leaderboard.
    var friendNames: [String] {
        (club?.club.standings ?? []).map(\.name).filter { $0 != displayName && $0 != GameState.unnamed }
    }
    var requestStyle: (MSMessagesAppPresentationStyle) -> Void = { _ in }
    var sendScore: (Capture) -> Void = { _ in }
    var resend: (GameState) -> Void = { _ in }
    var openExternally: (URL) -> Void = { _ in }

    var localID: String {
        #if DEBUG
        if debugFriend { return Self.debugFriendIDs[debugSeat] }
        #endif
        return deviceID
    }

    /// Whose Pop Quiz save this is: the phone's own player in every chat (not the per-chat id),
    /// so a finished quiz shows its report card in any chat. Debug seats keep their own.
    var quizPlayer: String { earnsStamps ? QuizSave.owner : localID }

    /// Stamps belong to this device's own player, not the debug friend.
    var earnsStamps: Bool {
        #if DEBUG
        return !debugFriend
        #else
        return true
        #endif
    }

    var hasPlayedThisGame: Bool { game?.hasPlayed(localID) ?? false }
    var displayName: String {
        #if DEBUG
        if debugFriend { return Self.debugFriendNames[debugSeat] }
        #endif
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? GameState.unnamed : String(trimmed.prefix(20))
    }

    /// One web view for the whole session, so a round survives switching between compact and expanded.
    lazy var webView: WKWebView = makeWebView()
    private var loadingObservation: NSKeyValueObservation?

    func showGame(_ state: GameState?) {
        canResend = false
        bubbleMissing = 0
        versus = nil
        versusPlay = nil
        comingSoon = state?.game.isComingSoon == true ? state?.game : nil
        if comingSoon != nil { game = nil; captured = nil; screen = .home; return }
        game = state
        if let state { current = state.game }
        captured = nil
        screen = hasPlayedThisGame ? .scores : .home
    }

    /// Today's game in this chat with whoever has played it so far: the tapped bubble, or what this device has seen.
    func soFar(_ game: Game) -> GameState? {
        // Dles: only once a game is picked, and only that one.
        if game == .dles && dle == nil { return nil }
        let dle = game == .dles ? self.dle : nil
        if let tapped = self.game, tapped.game == game, tapped.dle?.id == dle?.id, !tapped.players.isEmpty { return tapped }
        return gameLog?.today(game, dle: dle)
    }

    /// Today's game, if you've already played it in this chat. For dles, the one being played.
    func playedToday(_ game: Game) -> GameState? {
        if game == .dles && dle == nil { return nil }
        return gameLog?.playedToday(game, by: localID, dle: game == .dles ? dle : nil)
    }

    func openToday(_ state: GameState) {
        showGame(state)
        canResend = true
        requestStyle(.expanded)
    }

    func play(_ game: Game) {
        Debug.event("play", game: game.rawValue)
        if current != game { captured = nil }
        let wasVersus = versusMode
        versusMode = false
        if game.isNative {
            // A friend's bubble sets the day, so everyone gets the same quiz even across time zones.
            let day = (self.game?.game == game ? self.game?.day : nil) ?? game.todayKey()
            if quiz?.quiz.day != day || quiz?.player != quizPlayer {
                #if DEBUG
                QuizSave.adoptPerChatSaves(skip: Set(Self.debugFriendIDs))
                #else
                QuizSave.adoptPerChatSaves()
                #endif
                quiz = QuizSession(day: day, player: quizPlayer)
            }
            current = game
            screen = .playing
            requestStyle(.expanded)
            return
        }
        if game == .dles {
            // A friend's dle bubble opens their game straight away; otherwise pick one from the list
            // (or carry on with the one that's open).
            // The web view still has the list or the picked game open (not another game's site).
            let onPage = { (d: Dle?) in self.webView.url.map { d?.sameSite($0) ?? Dle.isDirectory($0) } ?? false }
            let wasDles = current == .dles && !wasVersus && (onPage(nil) || onPage(dle))
            current = game
            screen = .playing
            if let tapped = self.game, tapped.game == .dles, let theirs = tapped.dle, theirs.id != dle?.id || !onPage(theirs) || wasVersus {
                dle = theirs
                captured = nil
                reload()
            } else if !wasDles || loadFailed || loadStalled {
                if !wasDles { dle = nil; captured = nil }
                reload()
            }
            requestStyle(.expanded)
            return
        }
        current = game
        screen = .playing
        if webView.url.map(game.isOwn) != true || wasVersus || loadFailed || loadStalled { reload() }
        requestStyle(.expanded)
    }

    func reload() {
        loadFailed = false
        webView.stopLoading()
        startWatchdog()
        pageLoad?.cancel()
        pageLoad = Task { @MainActor [weak self] in
            guard let self else { return }
            let safe = await TrackerBlock.start(in: webView)
            guard !Task.isCancelled else { return }
            guard safe else {
                Debug.error("tracker_block_failed", game: current.rawValue)
                loadFailed = true
                return
            }
            webView.load(URLRequest(url: playingURL))
        }
    }
    private var pageLoad: Task<Void, Never>?

    /// Gives the page 10 seconds to appear before offering to try again.
    private func startWatchdog() {
        pageReady = false
        loadStalled = false
        watchdog?.cancel()
        watchdog = Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, let self, !self.pageReady, !self.loadFailed else { return }
            testLog.notice("load stalled game=\(self.current.rawValue, privacy: .public)")
            Debug.error("load_stalled", game: self.current.rawValue, self.webView.url?.host)
            self.loadStalled = true
        }
    }

    fileprivate func pageIsReady() {
        pageReady = true
        loadStalled = false
        isLoading = false
        watchdog?.cancel()
    }

    func openInSafari() { openExternally(playingURL) }

    func goHome() {
        screen = .home
        closePopup()
    }

    func closePopup() {
        popup?.stopLoading()
        popup = nil
    }

    func showClub() {
        Debug.event("screen", "club")
        screen = .club
        requestStyle(.expanded)
    }

    /// Stays in the small drawer, so stickers can be dropped straight onto the chat.
    func showStickers() {
        Debug.event("screen", "stickers")
        screen = .stickers
    }

    func showStamps() {
        Debug.event("screen", "stamps")
        screen = .stamps
        requestStyle(.expanded)
    }

    func close() {
        screen = versusMode && versus != nil ? .versus : hasPlayedThisGame ? .scores : .home
        requestStyle(.compact)
    }

    func send(_ capture: Capture) {
        // Without a name you'd be "Player" to everyone: ask once, right before the first score goes out.
        if needsName {
            pendingSend = capture
            askingName = true
            requestStyle(.expanded)
            return
        }
        captured = nil
        sendScore(capture)
    }

    /// Asking for your name before a score goes out.
    @Published var askingName = false
    private var pendingSend: Capture?

    var needsName: Bool {
        #if DEBUG
        if debugFriend { return false }
        #endif
        return GameState.needsName(name)
    }

    /// Saves the name (if one was typed) and sends the score that was waiting for it.
    func finishNaming(_ typed: String) {
        let n = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        if !n.isEmpty { name = String(n.prefix(20)) }
        askingName = false
        testLog.notice("named name=\(self.displayName, privacy: .public)")
        guard let capture = pendingSend else { return }
        pendingSend = nil
        captured = nil
        sendScore(capture)
    }

    fileprivate func received(sharedText: String, guesses: String? = nil) {
        if current == .dles {
            // Shared before we noted which game this is: it's the page that's open.
            let page = webView.url.flatMap { Dle.isDirectory($0) ? nil : $0 }
            guard let picked = dle ?? page.map({ Dle(url: $0) }), let capture = ShareParser.dle(sharedText, dle: picked) else {
                Debug.error("capture_failed", game: "dles:" + (dle?.id ?? page?.host ?? "-"), sharedText)
                return
            }
            Debug.event("capture", game: "dles:" + picked.id, "score=\(capture.score) day=\(capture.day ?? "-")")
            dle = capture.dle
            captured = capture
            testLog.notice("captured game=dles dle=\(picked.id, privacy: .public) day=\(capture.day ?? "-", privacy: .public) score=\(capture.score, privacy: .public) shown=\(capture.format(), privacy: .public) marks=\(capture.marks ?? "-", privacy: .public)")
            return
        }
        if var capture = current.parse(sharedText) {
            capture.guesses = guesses
            #if DEBUG
            if capture.guesses == nil, let sample = debugGuesses { capture.guesses = sample }
            #endif
            captured = capture
            Debug.event("capture", game: capture.game.rawValue,
                        "score=\(capture.score) day=\(capture.day ?? "-") guesses=\(capture.guesses == nil ? "no" : "yes")")
            testLog.notice("captured game=\(capture.game.rawValue, privacy: .public) day=\(capture.day ?? "-", privacy: .public) score=\(capture.score, privacy: .public) rounds=\(capture.rounds?.map(String.init).joined(separator: ",") ?? "-", privacy: .public) marks=\(capture.marks ?? "-", privacy: .public) guesses=\(capture.guesses ?? "-", privacy: .public)")
        } else {
            // The page shared or copied something we couldn't read as a score: keep the text, so the
            // reader can be fixed for whatever the game changed.
            Debug.error("capture_failed", game: current.rawValue, sharedText)
        }
    }

    #if DEBUG
    /// Debug only: pretend the game's Share button was tapped, by copying a sample result through
    /// the page's own clipboard API, so it goes through the same hook as a real share.
    /// Sample MapTap guesses for the fake share (a real page only has them after a real game).
    private var debugGuesses: String?

    func debugFakeShare() {
        let text = sampleShare(for: current)
        switch current {
        case .maptap:
            debugGuesses = debugFriend ? "Reykjavik~340|Nairobi~1210|Lima~95|Osaka~0|Perth~2400"
                                       : "Reykjavik~610|Nairobi~480|Lima~2210|Osaka~150|Perth~3900"
        case .krillion:
            debugGuesses = debugFriend ? "Penguin~30|Saturn~60|—~0|Lasagna~85|Tuba~10|Oslo~100|Kiwi~30"
                                       : "Dolphin~10|Mars~30|Haiku~60|Pizza~10|Violin~15|Paris~30|Mango~100"
        case .kabloom:
            debugGuesses = debugFriend ? "Glove~8061|Buzz~10577|Terms and conditio~16721|Muffin~7396|—~-1"
                                       : "Ring~12667|Beep~7642|Cookie~15893|Chocolate brownie~15439|Christmas tree~11778|Shield~8869|Star~7256|—~-1"
        default:
            debugGuesses = nil
        }
        let js = "navigator.clipboard.writeText(\(Self.jsString(text))).catch(function(){})"
        webView.evaluateJavaScript(js) { _, _ in }
        // Also parse directly, in case the page isn't loaded or swallows the clipboard call.
        received(sharedText: text)
    }

    /// Debug only: pretend MapTap took in a Versus score. Goes through the page's own message
    /// channel, the same way the real hook reports one. Playing second also gets MapTap's verdict.
    func debugFakeVersus() {
        let second = versus?.challenge != nil
        let score = [884, 907, 861][debugSeat]
        var body: [String: Any] = ["versus": "played", "challenge": versus?.challenge ?? "dbg\(Int.random(in: 1000...9999))",
                                   "score": score, "rounds": [100, 98, 92, 81, 64].map { $0 - debugSeat * 3 },
                                   "me": myMapTapName ?? "", "opponent": versus?.host.mt ?? ""]
        if second, let theirs = versus?.sides.first(where: { $0.score != nil })?.score {
            // The other player created this match, so we're MapTap's "opponent".
            body["result"] = score > theirs ? "OPPONENT_WIN" : score < theirs ? "CHALLENGER_WIN" : "DRAW"
            body["callerIsChallenger"] = false
            body["challengerScore"] = theirs
            body["opponentScore"] = score
        }
        let json = (try? JSONSerialization.data(withJSONObject: body)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        webView.evaluateJavaScript("try{window.webkit.messageHandlers.shared.postMessage(\(json))}catch(e){}") { [weak self] _, error in
            // The page may not be up (no network); report it directly then.
            if error != nil { Task { @MainActor in self?.receivedVersus(body) } }
        }
    }

    func sampleShare(for game: Game) -> String {
        switch game {
        case .krillion:
            // Real tier emoji from krillion.io: 🫧10 🤡15 🐟30 🦑60 🏮85 🌟100, ⬛ miss.
            if debugSeat == 2 { return "Krillion #146 🦐\n215\n\n🦑🐟🫧🦑🤡🐟🫧\n\nhttps://krillion.io" }
            if debugFriend { return "Krillion #146 🦐\n315\n\n🐟🦑⬛🏮🫧🌟🐟\n\nhttps://krillion.io" }
            return "Krillion #146 🦐\n255\n\n🫧🐟🦑🫧🤡🐟🌟\n\nhttps://krillion.io"
        case .maptap:
            // A real MapTap share (Abs's, December 8), dated today; "Sam" gets a second one.
            if debugSeat == 2 { return "www.maptap.gg \(Game.maptap.todayKey())\n70🙂 81👍 40😬 95🔥 66😐\nFinal score: 690" }
            if debugFriend { return "www.maptap.gg \(Game.maptap.todayKey())\n92🎯 55😐 71🙂 88🤩 60😬\nFinal score: 712" }
            return "www.maptap.gg \(Game.maptap.todayKey())\n85💫 68🙂 65😐 80🤗 47😨\nFinal score: 664"
        case .globle:
            return "🌎 Dec 10, 2026 🌍\n🔥 1 | Avg. Guesses: 4\n🟨🟧🟥🟩 = 4\n\nhttps://globle-game.com\n#globle"
        case .framed:
            return "Framed #1735\n🎥 🟥 🟥 🟩 ⬛ ⬛ ⬛\n\nhttps://framed.wtf"
        case .contexto:
            return "I played contexto.me 12/10/2026 and got it in 45 guesses.\n\n🟩🟩 5\n🟨🟨🟨 8\n🟥🟥🟥🟥 32"
        case .popquiz:
            return ""
        case .dles:
            if dle == nil { dle = Dle(url: URL(string: "https://www.nytimes.com/games/wordle/index.html")!, name: "NYT Wordle") }
            return ["Wordle 1,642 4/6\n\n⬛🟨⬛⬛⬛\n🟨⬛🟩⬛⬛\n🟩🟩🟩⬛🟩\n🟩🟩🟩🟩🟩",
                    "Wordle 1,642 3/6\n\n⬛⬛🟩⬛🟨\n🟩🟩🟩⬛🟩\n🟩🟩🟩🟩🟩",
                    "Wordle 1,642 X/6\n\n⬛⬛⬛⬛⬛\n⬛🟨⬛⬛⬛\n🟨⬛🟩⬛⬛\n⬛🟩🟩⬛⬛\n🟩🟩🟩⬛⬛\n🟩🟩🟩⬛🟩"][debugSeat]
        case .kabloom:
            let n = Int.random(in: 2...8)
            return "Kabloom #46 · \(n)/8\n\(String(repeating: "🟩", count: n))\(n < 8 ? "💥" : "")\(String(repeating: "⬛", count: max(0, 7 - n)))\nkabloom.io"
        }
    }

    private static func jsString(_ s: String) -> String {
        let data = try? JSONSerialization.data(withJSONObject: [s])
        let array = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return "\(array)[0]"
    }
    #endif

    /// When the player last dragged inside the game page.
    private(set) var lastDragInPage: Date?

    private func makeWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        #if TESTER_LOG
        if canHint {
            config.userContentController.add(WeakScriptHandler(self), contentWorld: .defaultClient, name: "diveRound")
        }
        #endif
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // Catch each game's own Share / Copy result so we can read the score without scraping the page.
        config.userContentController.addUserScript(WKUserScript(source: Self.shareHookScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(WeakScriptHandler(self), name: "shared")
        config.userContentController.addUserScript(WKUserScript(source: VersusScript.source, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        config.userContentController.addUserScript(WKUserScript(source: DlesScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        view.navigationDelegate = self
        view.uiDelegate = self
        view.isOpaque = false
        // Keep drags inside the game: without this, a drag on a page that doesn't scroll
        // (MapTap's globe) is taken by Messages and collapses the sheet / moves the chat.
        // Messages treats a downward drag on the sheet as "collapse", even when the drag is
        // meant for the game (MapTap's globe). We note when a drag starts in the page so the
        // view controller can undo that collapse (see MessagesViewController.didTransition).
        view.scrollView.bounces = false
        let hold = UIPanGestureRecognizer(target: self, action: #selector(heldDrag(_:)))
        hold.cancelsTouchesInView = false
        hold.delaysTouchesEnded = false
        hold.delaysTouchesBegan = false
        hold.delegate = self
        view.addGestureRecognizer(hold)
        view.configuration.userContentController.addUserScript(WKUserScript(source: Self.noOverscrollScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        config.userContentController.addUserScript(WKUserScript(source: PageReady.source, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        view.backgroundColor = UIColor(red: 1.0, green: 0.97, blue: 0.96, alpha: 1)
        #if DEBUG
        if #available(iOS 16.4, *) { view.isInspectable = true }
        #endif
        loadingObservation = view.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
            let loading = view.isLoading
            Task { @MainActor in
                guard let self else { return }
                self.isLoading = loading && !self.pageReady
            }
        }
        return view
    }

    @objc private func heldDrag(_ g: UIPanGestureRecognizer) {
        if g.state == .began || g.state == .changed { lastDragInPage = Date() }
    }

    private static let noOverscrollScript = """
    (function(){var s=document.createElement('style');s.textContent='html,body{overscroll-behavior:none !important;}';(document.head||document.documentElement).appendChild(s);})();
    """

    private static let shareHookScript = """
    (function () {
      if (window.__kcHooked) return; window.__kcHooked = true;
      // MapTap keeps each round's city and distance (km) in localStorage; send them along with the result.
      function clip(v) { return String(v == null ? '' : v).replace(/[|~]/g, ' ').trim().slice(0, 18); }
    \(KrillionScript.source)
    \(GuessScript.source)
      function guesses() {
        try {
          if (/krillion/.test(location.hostname)) return krillionAnswers();
          if (!/maptap/.test(location.hostname)) return savedGuesses(location.hostname);
          var h = JSON.parse(localStorage.getItem('maptap_history') || '{}');
          var k = (typeof getTodayKey === 'function') ? getTodayKey() : null;
          var e = (k && h[k]) || h[Object.keys(h).pop()];
          var live = (typeof gameState !== 'undefined' && gameState && gameState.roundData) || [];
          var rd = [e && e.roundData, live, e && e.rounds].filter(function (a) { return a && a.length; })[0] || [];
          return rd.map(function (r) {
            var n = clip(r.cityName || r.targetCity);
            var d = Number(r.distance); return isFinite(d) ? n + '~' + Math.round(d) : n;
          }).join('|').slice(0, 200);
        } catch (x) { return ''; }
      }
      try {
        if (/krillion/.test(location.hostname) && window.fetch) {
          var realFetch = window.fetch;
          window.fetch = function (u, o) {
            // The game's request always goes out untouched; only then do we look at it.
            var sent = realFetch.apply(window, arguments);
            try {
              if (isSubmit(u && u.url || u, o)) {
                sent.then(function (r) { if (r.ok) return r.clone().json().then(function (d) { noteTry(o, d); }); }).catch(function () {});
              }
            } catch (e) {}
            return sent;
          };
        }
      } catch (e) {}
      function report(t) { try { if (t) window.webkit.messageHandlers.shared.postMessage({ text: String(t), guesses: guesses() }); } catch (e) {} }
      try {
        if (navigator.clipboard && navigator.clipboard.writeText) {
          var write = navigator.clipboard.writeText.bind(navigator.clipboard);
          navigator.clipboard.writeText = function (t) { report(t); return write(t); };
        }
      } catch (e) {}
      try {
        if (navigator.share) {
          var share = navigator.share.bind(navigator);
          navigator.share = function (d) {
            var t = [d && d.title, d && d.text, d && d.url].filter(Boolean).join('\\n');
            report(t);
            // A daily result goes straight to the chat: skip the share sheet that would cover the Send button.
            // So does a dle's ("Wordle 1,642 4/6", a grid of coloured squares).
            if (/Final score|krillion|kabloom|globle|contexto/i.test(t) || (location.hostname !== '\(Dle.directoryHost)' && !/maptap/.test(location.hostname) && /\\d\\s*\\/\\s*\\d|#\\d|\\uD83D\\uDFE9|\\uD83D\\uDFE8|\\u2B1B|\\u2B1C/.test(t))) { return Promise.resolve(); }
            return share(d);
          };
        }
      } catch (e) {}
      // Some games copy through a hidden textarea and document.execCommand('copy'), then remove it
      // straight away, so read the selection now rather than later.
      document.addEventListener('copy', function (e) {
        var t = '';
        try {
          var a = (e.target && typeof e.target.value === 'string') ? e.target : document.activeElement;
          if (a && typeof a.value === 'string' && a.selectionEnd > a.selectionStart) t = a.value.substring(a.selectionStart, a.selectionEnd);
        } catch (x) {}
        if (!t) t = String(window.getSelection());
        report(t);
      }, true);
    })();
    """
}

extension AppModel: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        #if TESTER_LOG
        if message.name == "diveRound" {
            guard canHint, message.frameInfo.isMainFrame, let index = message.body as? Int,
                  (-1...6).contains(index) else { return }
            diveRound = index
            return
        }
        #endif
        if let text = message.body as? String { return received(sharedText: text) }
        guard let body = message.body as? [String: Any] else { return }
        if body["ready"] != nil { return pageIsReady() }
        if body["versus"] != nil { return receivedVersus(body) }
        if let name = body["dlePick"] as? String, let url = (body["url"] as? String).flatMap(URL.init(string:)) {
            pendingDle = (name, url)
            return
        }
        guard let text = body["text"] as? String else { return }
        let guesses = (body["guesses"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        received(sharedText: text, guesses: guesses)
    }
}

extension AppModel: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard webView === self.webView else { return }
        // A navigation that was replaced or called off leaves the page as it was.
        let code = (error as NSError).code
        if code == NSURLErrorCancelled { return }
        if code == 102 { return pageIsReady() }   // WebKit: handed off elsewhere (e.g. to Safari)
        watchdog?.cancel()
        Debug.error("load_failed", game: current.rawValue, "\((error as NSError).domain) \(code) \(webView.url?.host ?? "-")")
        loadFailed = true
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard webView === self.webView else { return }
        startWatchdog()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === self.webView else { return }
        pageIsReady()
    }

    /// The sign-in pop-up closed itself (signed in, or cancelled).
    func webViewDidClose(_ webView: WKWebView) {
        if webView === popup { popup = nil }
    }

    /// iOS shut the page down (usually to save memory): load it again rather than leave it blank.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard webView === self.webView else { return }
        testLog.notice("page was shut down; loading again")
        Debug.error("page_killed", game: current.rawValue)
        if screen == .playing { reload() } else { loadFailed = true }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        guard webView === self.webView else { return }
        loadFailed = false
    }

    // Keep the current game's own site inside the chat; open everything else in Safari.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if webView === self.webView, current == .dles, !versusMode, action.targetFrame?.isMainFrame ?? true, let url = action.request.url {
            noteDle(url, tapped: action.navigationType == .linkActivated)
        }
        if let url = action.request.url, action.targetFrame?.isMainFrame ?? true,
           let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
           !current.isOwn(url), !Self.isSignIn(url), action.navigationType == .linkActivated {
            openExternally(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    /// Dles: leaving the list for a game picks that game; going back to the list puts it down.
    private func noteDle(_ url: URL, tapped: Bool) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
        if Dle.isDirectory(url) {
            if dle != nil { dle = nil; captured = nil }
            return
        }
        if let dle, dle.sameSite(url) { return }
        // A game that moved to another address on the way in keeps the name it was picked by.
        let redirected = !tapped && dlePickedAt.map { Date().timeIntervalSince($0) < 8 } == true
        let name = pendingDle?.name ?? (redirected ? dle?.n : nil)
        pendingDle = nil
        dlePickedAt = Date()
        dle = Dle(url: url, name: name)
        captured = nil
        testLog.notice("dle picked name=\(self.dle?.n ?? "-", privacy: .public) id=\(self.dle?.id ?? "-", privacy: .public)")
    }

    /// Sign-in pages a game opens in a pop-up window (MapTap Versus needs an account).
    static func isSignIn(_ url: URL) -> Bool {
        guard let h = url.host?.lowercased() else { return false }
        return h.hasSuffix("firebaseapp.com") || h == "accounts.google.com" || h == "appleid.apple.com"
    }

    // Links with target="_blank": load the game's own pages here, others in Safari.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // A sign-in pop-up has to stay a real pop-up (it reports back to the page that opened it).
        let blank = action.request.url.map { $0.absoluteString.isEmpty || $0.absoluteString == "about:blank" } ?? true
        if webView === self.webView, versusMode, blank || action.request.url.map(Self.isSignIn) == true {
            let child = WKWebView(frame: webView.bounds, configuration: configuration)
            child.navigationDelegate = self
            child.uiDelegate = self
            popup = child
            return child
        }
        if let url = action.request.url {
            if current.isOwn(url) { webView.load(URLRequest(url: url)) } else { openExternally(url) }
        }
        return nil
    }
}

/// Avoids the retain cycle WKUserContentController would create with the model.
@MainActor
private final class WeakScriptHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

extension AppModel: UIGestureRecognizerDelegate {
    // Let the page's own gestures (globe drag, scrolling) run alongside our drag claim.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}
