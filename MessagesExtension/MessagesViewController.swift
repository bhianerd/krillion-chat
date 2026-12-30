@preconcurrency import Messages
import Combine
import SwiftUI
import UIKit

final class MessagesViewController: MSMessagesAppViewController {
    private let model = AppModel()
    private let sheetLock = SheetLock()
    private var screenWatch: AnyCancellable?
    private var keyboardWatch: [NSObjectProtocol] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        model.sendCard = { [weak self] play, used in self?.sendCard(play, used: used) }
        model.requestStyle = { [weak self] style in
            guard let self, self.presentationStyle != style else { return }
            self.requestPresentationStyle(style)
        }
        model.sendScore = { [weak self] capture in self?.sendScore(capture) }
        model.resend = { [weak self] state in self?.send(state) }
        model.sendVersus = { [weak self] match in self?.sendVersus(match) }
        model.openExternally = { [weak self] url in self?.extensionContext?.open(url) }

        let host = UIHostingController(rootView: RootView(model: model))
        host.view.backgroundColor = .clear
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)

        // While a game page is open, keep drags in the page from moving the Messages sheet.
        screenWatch = model.$screen.removeDuplicates().sink { [weak self] screen in
            guard let self else { return }
            self.sheetLock.set(screen == .playing, in: self, host: host)
        }

        // Make room for the keyboard ourselves (see AppModel.keyboardOverlap).
        let center = NotificationCenter.default
        for name in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardWillHideNotification] {
            keyboardWatch.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                MainActor.assumeIsolated { self?.keyboardMoved(note) }
            })
        }
    }

    /// How much of our view the keyboard covers, so the game page can end above it.
    private func keyboardMoved(_ note: Notification) {
        var overlap: CGFloat = 0
        if note.name != UIResponder.keyboardWillHideNotification,
           let end = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
           let screen = view.window?.screen {
            let kb = view.convert(end, from: screen.coordinateSpace)
            overlap = KeyboardRoom.overlap(viewHeight: view.bounds.height, keyboardTop: kb.minY, keyboardHeight: kb.height)
        }
        if abs(overlap - model.keyboardOverlap) > 0.5 { model.keyboardOverlap = overlap }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Ancestors (and any sheet gestures on them) only exist once we're on screen.
        sheetLock.refresh(in: self)
    }

    // MARK: - Conversation lifecycle

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        model.presentationStyle = presentationStyle
        load(conversation, message: conversation.selectedMessage)
        #if TESTER_LOG
        model.appOpened()
        #endif
    }

    /// The app is closing or going to the background: send the debug log now (TestFlight builds only).
    override func willResignActive(with conversation: MSConversation) {
        super.willResignActive(with: conversation)
        Debug.flush()
    }

    /// A bubble arrived while the app was open: remember who has played, so a game started here joins it.
    override func didReceive(_ message: MSMessage, conversation: MSConversation) {
        super.didReceive(message, conversation: conversation)
        // The card on screen was just answered or finished.
        if let play = message.url.flatMap(CardPlay.from), model.screen == .card, model.cardPlay?.key == play.key {
            model.showCard(play)
            return
        }
        guard let state = message.url.flatMap(GameLink.state(from:)), let log = model.gameLog else { return }
        _ = log.merge(state)
        model.objectWillChange.send()
    }

    /// A game bubble was tapped while the app was already open.
    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        super.didSelect(message, conversation: conversation)
        load(conversation, message: message)
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.willTransition(to: presentationStyle)
        model.presentationStyle = presentationStyle
    }

    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.didTransition(to: presentationStyle)
        sheetLock.refresh(in: self)
        // A drag inside the game page (e.g. spinning MapTap's globe) gets read by Messages as
        // "pull the sheet down". If we were mid-game and the drag started in the page, put it back.
        if presentationStyle == .compact, model.screen == .playing,
           let drag = model.lastDragInPage, Date().timeIntervalSince(drag) < 1.5 {
            testLog.notice("collapse from in-game drag; re-expanding")
            requestPresentationStyle(.expanded)
        }
    }

    private func load(_ conversation: MSConversation, message: MSMessage?) {
        model.deviceID = conversation.localParticipantIdentifier.uuidString
        model.chatSize = conversation.remoteParticipantIdentifiers.count + 1
        #if DEBUG
        // The simulator only has one-to-one chats: pretend there's a third person, to test a game still under way.
        if model.debugThreeInChat { model.chatSize = max(model.chatSize, 3) }
        #endif
        ClubStore.adoptOldKey(local: conversation.localParticipantIdentifier,
                              remote: conversation.remoteParticipantIdentifiers)
        model.logKey = ClubStore.key(local: conversation.localParticipantIdentifier,
                                     remote: conversation.remoteParticipantIdentifiers)
        let log = model.gameLog!
        // A MapTap Versus bubble: a 1v1 of its own, outside the daily games and the club table.
        if let match = message?.url.flatMap(VersusMatch.from) {
            loadClub(conversation, opened: nil)
            model.showVersus(match)
            testLog.notice("versus opened key=\(match.key, privacy: .public) turn=\(String(describing: match.turn(for: self.model.localID)), privacy: .public)")
            requestPresentationStyle(.expanded)
            return
        }
        // A card somebody played.
        if let play = message?.url.flatMap(CardPlay.from) {
            loadClub(conversation, opened: nil)
            model.showCard(play)
            requestPresentationStyle(.expanded)
            return
        }
        let bubble = message?.url.flatMap(GameLink.state(from:))
        let state = bubble.map(log.merge)
        loadClub(conversation, opened: state)
        if model.earnsStamps {
            let champions = model.club?.lastChampion?.components(separatedBy: " & ") ?? []
            // Until you've picked a name, everyone is "Player".
            if model.displayName != "Player", champions.contains(model.displayName) { model.newStamps += model.stampBook.wonTheWeek() }
            if let state {
                let finished = state.isFinished(expected: max(model.chatSize, state.players.count))
                model.newStamps += model.stampBook.saw(state, me: model.localID, chat: log.chatKey, finished: finished)
            }
        }
        model.showGame(state)
        // Someone started this day's game in a bubble of their own, so this one is missing people
        // this phone knows have played: offer to send one bubble with everyone in it.
        if let bubble, let state, model.hasPlayedThisGame, state.players.count > bubble.players.count {
            model.canResend = true
            model.bubbleMissing = state.players.count - bubble.players.count
            testLog.notice("bubble behind by \(self.model.bubbleMissing, privacy: .public) title=\(state.title, privacy: .public)")
        }
        if message != nil && model.screen == .scores { requestPresentationStyle(.expanded) }
    }

    // MARK: - Club leaderboard

    private func loadClub(_ conversation: MSConversation, opened state: GameState?) {
        let store = ClubStore(chatKey: ClubStore.key(local: conversation.localParticipantIdentifier,
                                                     remote: conversation.remoteParticipantIdentifiers))
        if model.earnsStamps { store.rememberPlayer(model.displayName) }
        model.clubStore = store
        var saved = store.load()
        if let state {
            if let club = state.club { saved = store.merge(club) }
            // Pop Quiz report cards for the GPA board, from this week's bubbles (old apps don't carry a board).
            let thisWeek = state.club.map { $0.w == saved.club.w } ?? QuizGrade.days(around: state.day, length: 7).contains(Game.popquiz.todayKey())
            if state.game == .popquiz, thisWeek {
                saved = store.addGrades(day: state.day, Dictionary(state.players.compactMap { p in p.marks.map { (p.name, $0) } }, uniquingKeysWith: { a, _ in a }))
            }
            // A bubble from an earlier week must not count again this week.
            // A game counts once everyone has played, or once its day is over (whoever missed it gets a 0).
            let expected = max(model.chatSize, state.players.count)
            if state.club?.w == saved.club.w, state.isFinished(expected: expected) {
                saved = store.add(saved.club.result(for: state, expected: expected))
            }
        }
        model.club = saved
        logClub(saved)
    }

    private func logClub(_ saved: ClubStore.Saved) {
        let table = saved.club.standings.map { "\($0.name):\($0.wins)/\($0.played)" }.joined(separator: ",")
        testLog.notice("club week=\(saved.club.w, privacy: .public) games=\(saved.club.r.count, privacy: .public) table=\(table, privacy: .public) headline=\(saved.club.headline ?? "-", privacy: .public) last=\(saved.lastChampion ?? "-", privacy: .public)")
    }

    // MARK: - Sending

    private func sendScore(_ capture: Capture) {
        guard let conversation = activeConversation else { return }
        let tapped = model.game?.game == capture.game && model.game?.dle?.id == capture.dle?.id ? model.game : nil
        let log = model.gameLog ?? GameLog(chatKey: ClubStore.key(local: conversation.localParticipantIdentifier,
                                                                  remote: conversation.remoteParticipantIdentifiers))
        // A typed-in score has no day of its own: keep the tapped game's day, or let the log pick today's.
        let state = log.record(.init(id: model.localID, name: model.displayName, score: capture.score, rounds: capture.rounds, marks: capture.marks, guesses: capture.guesses, outOf: capture.outOf),
                        game: capture.game, day: capture.day ?? tapped?.day, opened: tapped, dle: capture.dle)
        if model.earnsStamps {
            let finished = state.isFinished(expected: max(model.chatSize, state.players.count))
            let before = model.stampBook.daysPlayed
            model.newStamps += model.stampBook.played(state, me: model.localID, chat: log.chatKey, finished: finished)
            let after = model.stampBook.daysPlayed
            model.newGames += Game.playable.filter { before < $0.unlockDays && $0.unlockDays <= after }
        }
        send(state)
    }

    private func sendVersus(_ match: VersusMatch) {
        guard let conversation = activeConversation else { return }
        let me = model.localID
        let layout = MSMessageTemplateLayout()
        layout.image = VersusCard.image(match: match)
        layout.caption = match.headline
        switch match.turn(for: me) {
        case .finished: layout.subcaption = "MapTap Versus · tap for the match"
        case .waiting where match.challenge == nil: layout.subcaption = "Tap to accept. Needs a free MapTap account"
        default: layout.subcaption = "MapTap Versus · tap to take your turn"
        }
        let selected = conversation.selectedMessage
        let continuing = selected?.url.flatMap(VersusMatch.from)?.sameMatch(as: match) ?? false
        let message = MSMessage(session: (continuing ? selected?.session : nil) ?? MSSession())
        message.layout = layout
        message.url = match.url
        message.summaryText = match.headline
        let roster = match.sides.map { "\($0.name):\($0.score.map(String.init) ?? "-")" }.joined(separator: ",")
        Debug.event("versus_send", game: "maptap_versus", "sides=\(match.sides.count)")
        testLog.notice("versus sent key=\(match.key, privacy: .public) challenge=\(match.challenge ?? "-", privacy: .public) sides=\(roster, privacy: .public) headline=\(match.headline, privacy: .public)")
        conversation.send(message) { [weak self] error in
            guard error != nil else { return }
            DispatchQueue.main.async { self?.activeConversation?.insert(message, completionHandler: nil) }
        }
        model.showVersus(match)
        requestPresentationStyle(.compact)
    }

    /// Sends a card to the chat, or its update into the same bubble. `used` is the card of yours it uses up.
    private func sendCard(_ play: CardPlay, used: Int?) {
        guard let conversation = activeConversation else { return }
        let selected = conversation.selectedMessage
        let continuing = selected?.url.flatMap(CardPlay.from)?.key == play.key
        let layout = MSMessageTemplateLayout()
        let picture = CardBubble.image(play)
        layout.image = picture
        layout.caption = play.headline
        layout.subcaption = Card.deck[play.card].task
        let message = MSMessage(session: (continuing ? selected?.session : nil) ?? MSSession())
        message.layout = layout
        message.url = play.url
        message.summaryText = play.headline
        Debug.event("card_send", "card=\(play.card + 1) done=\(play.done) reply=\(play.reply.map { String($0 + 1) } ?? "-") picture=\(picture.map { "\(Int($0.size.width))x\(Int($0.size.height))" } ?? "none")")
        testLog.notice("card picture=\(picture.map { "\($0.size) \($0.scale) cg=\($0.cgImage != nil)" } ?? "none", privacy: .public)")
        conversation.send(message) { [weak self] error in
            testLog.notice("card send error=\(error.map { "\($0)" } ?? "none", privacy: .public)")
            guard error != nil else { return }
            DispatchQueue.main.async { self?.activeConversation?.insert(message, completionHandler: nil) }
        }
        if let used, model.earnsStamps, let chat = model.clubStore?.chatKey { WeeklyPrizes(chat: chat).mark(used) }
        model.showCard(play)
        requestPresentationStyle(.compact)
    }

    private func send(_ game: GameState) {
        guard let conversation = activeConversation else { return }
        var state = game
        if model.earnsStamps, let i = state.players.firstIndex(where: { $0.id == model.localID }) {
            state.players[i].stamps = model.stampBook.tag
            _ = model.gameLog?.merge(state)
        }

        let expected = max(model.chatSize, state.players.count)
        let waiting = state.waitingCount(expected: expected)
        let finished = state.isFinished(expected: expected)

        // Carry this week's leaderboard (with this game, once it's finished) in the bubble.
        if let store = model.clubStore {
            if model.earnsStamps { store.rememberPlayer(model.displayName) }
            if state.game == .popquiz {
                store.addGrades(day: state.day, Dictionary(state.players.compactMap { p in p.marks.map { (p.name, $0) } }, uniquingKeysWith: { a, _ in a }))
                // Your other quizzes this week count here too, wherever you handed them in,
                // so your GPA is the same in every chat.
                if model.earnsStamps, model.displayName != "Player" {
                    for (day, marks) in QuizHistory.week(of: Game.popquiz.todayKey(), player: model.quizPlayer) {
                        store.addGrades(day: day, [model.displayName: marks])
                    }
                }
            }
            let current = store.load()
            let saved = finished ? store.add(current.club.result(for: state, expected: expected)) : current
            state.club = saved.club
            model.club = saved
            logClub(saved)
        }

        let roster = state.ranked.map { "\($0.name):\($0.score)\($0.marks.map { ":" + $0 } ?? "")" }.joined(separator: ",")
        Debug.event("send_score", game: state.dle.map { "dles:" + $0.id } ?? state.game.rawValue,
                    "players=\(state.players.count) expected=\(expected) waiting=\(waiting) finished=\(finished)")
        testLog.notice("sent title=\(state.title, privacy: .public) players=\(roster, privacy: .public) waiting=\(waiting, privacy: .public) winner=\(finished ? state.winnerLine : "-", privacy: .public)")

        let layout = MSMessageTemplateLayout()
        layout.image = ScoreCard.image(state: state, expected: expected)
        if finished {
            layout.caption = state.winnerLine
            layout.subcaption = state.club?.headline.map { "🏆 \($0) · tap for scores" } ?? "Tap to see everyone's scores"
        } else {
            layout.caption = "\(state.title) · \(state.players.count) of \(expected) played"
            layout.subcaption = "Haven't played? Tap to take your turn"
        }

        if let tag = state.players.first(where: { $0.id == model.localID })?.stamps, let n = Int(tag.prefix(while: \.isNumber)) {
            layout.trailingSubcaption = "📖 \(n) stamp\(n == 1 ? "" : "s")"
        }

        // Same session = the bubble updates in place instead of stacking up.
        let selected = conversation.selectedMessage
        let continuing = selected?.url.flatMap(GameLink.state(from:))?.sameGame(as: state) ?? false
        let session = (continuing ? selected?.session : nil) ?? MSSession()
        let message = MSMessage(session: session)
        message.layout = layout
        // Friends without the app get a link that opens the game's site in their browser.
        message.url = GameLink.url(for: state)
        message.summaryText = "\(model.displayName) \(state.game.playedVerb) \(state.title). Your turn!"

        conversation.send(message) { [weak self] error in
            guard error != nil else { return }
            // Sending straight away can be refused; put it in the text field so the user can tap send.
            DispatchQueue.main.async { self?.activeConversation?.insert(message, completionHandler: nil) }
        }

        model.showGame(state)
        requestPresentationStyle(.compact)
    }
}

/// Stops drags inside a game page (MapTap's globe, a page scrolled to its top) from moving the
/// Messages sheet. Messages' sheet works like any UIKit sheet: it follows the first scroll view it
/// finds in our views, and when that one is at its top a downward drag moves the sheet instead.
/// That scroll view was the game's WKWebView. While a game is open we hand the sheet a decoy
/// scroll view (never touched, never scrolls) to follow instead, the same trick as wrapping a
/// list in a paging TabView, and we switch off any sheet pan gestures that live on our ancestors.
/// The grabber and the header above the game still move the sheet.
@MainActor
final class SheetLock {
    private let decoy: UIScrollView = {
        let v = UIScrollView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        v.isUserInteractionEnabled = false
        v.isHidden = true
        v.scrollsToTop = false
        v.accessibilityElementsHidden = true
        return v
    }()
    private var on = false
    private var disabled: [UIGestureRecognizer] = []

    func set(_ on: Bool, in vc: UIViewController, host: UIViewController) {
        guard on != self.on else { return }
        self.on = on
        if on {
            vc.view.insertSubview(decoy, at: 0)
            for c in [vc, host] {
                c.setContentScrollView(decoy, for: .top)
                c.setContentScrollView(decoy, for: .bottom)
            }
        } else {
            decoy.removeFromSuperview()
            for c in [vc, host] {
                c.setContentScrollView(nil, for: .top)
                c.setContentScrollView(nil, for: .bottom)
            }
        }
        refresh(in: vc)
    }

    /// Re-check the sheet gestures above us (they come and go as Messages lays out the sheet).
    func refresh(in vc: UIViewController) {
        for g in disabled { g.isEnabled = true }
        disabled = []
        guard on, let root = vc.view else { return }
        var ancestor = root.superview
        var found: [String] = []
        while let v = ancestor {
            for g in v.gestureRecognizers ?? [] where g is UIPanGestureRecognizer && g.isEnabled {
                g.isEnabled = false
                disabled.append(g)
                found.append(String(describing: type(of: g)))
            }
            ancestor = v.superview
        }
        testLog.notice("sheet lock on; paused \(found.count, privacy: .public) ancestor pans: \(found.joined(separator: ","), privacy: .public)")
    }
}
