import Foundation
import Messages
import WebKit
import os
import Vision
import UIKit

/// Plain-text events the scripted simulator test reads back (no screenshots needed).
let testLog = Logger(subsystem: "com.bhianerd.krillionchat", category: "events")

/// Shared state between the Messages controller and the SwiftUI views.
@MainActor
final class AppModel: NSObject, ObservableObject {
    enum Screen { case home, playing, scores, club, stamps, stickers }

    @Published var presentationStyle: MSMessagesAppPresentationStyle = .compact
    @Published var screen: Screen = .home
    @Published var isLoading = false
    /// Set when the game's site can't be reached, so the page shows a friendly retry card.
    @Published var loadFailed = false
    /// Set when the game still isn't on screen after a while.
    @Published var loadStalled = false
    private var pageReady = false
    private var watchdog: Task<Void, Never>?

    /// The game in the bubble that was tapped, if any.
    @Published var game: GameState?
    /// The game being played right now (the site loaded in the web view).
    @Published var current: Game = .krillion
    /// This device's id in the current chat, and how many people are in it (including you).
    @Published var deviceID = ""
    @Published var chatSize = 2
    /// This chat's weekly leaderboard on this device.
    @Published var club: ClubStore.Saved?
    var clubStore: ClubStore?
    /// This chat's recent games on this device.
    var gameLog: GameLog?
    let stampBook = StampBook()
    /// Stamps just earned, waiting for their moment on screen.
    @Published var newStamps: [Stamp] = []
    /// Games just unlocked, waiting for theirs.
    @Published var newGames: [Game] = []
    /// The scores on screen came from this device rather than a tapped bubble, so offer to send them again.
    @Published var canResend = false

    /// Today's Pop Quiz, while it's being played (our own game, no website).
    @Published var quiz: QuizSession?

    /// The score the game shared or copied at the end of a round, waiting to be sent.
    @Published var captured: Capture?
    /// A result picture came in but its score couldn't be read: ask for it instead.
    @Published var imageUnreadable = false

    @Published var name: String = UserDefaults.standard.string(forKey: "kc.name") ?? "" {
        didSet {
            if stampBook.tryReviewCode(name) {
                Task { @MainActor in self.name = "" }
                return
            }
            UserDefaults.standard.set(name, forKey: "kc.name")
        }
    }

    #if DEBUG
    /// Debug only: act as another person in the chat (0 = you, 1 = Sam, 2 = Kim), so one simulator can play every seat.
    @Published var debugSeat = 0 {
        didSet { captured = nil }
    }
    var debugFriend: Bool { debugSeat != 0 }
    static let debugFriendIDs = ["", "00000000-0000-0000-0000-00000000F00D", "00000000-0000-0000-0000-000000000C1D"]
    static let debugFriendNames = ["", "Sam", "Kim"]
    #endif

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
        return trimmed.isEmpty ? "Player" : String(trimmed.prefix(20))
    }

    /// One web view for the whole session, so a round survives switching between compact and expanded.
    lazy var webView: WKWebView = makeWebView()
    private var loadingObservation: NSKeyValueObservation?

    func showGame(_ state: GameState?) {
        canResend = false
        game = state
        if let state { current = state.game }
        captured = nil
        screen = hasPlayedThisGame ? .scores : .home
    }

    /// Today's game, if you've already played it in this chat.
    func playedToday(_ game: Game) -> GameState? { gameLog?.playedToday(game, by: localID) }

    func openToday(_ state: GameState) {
        showGame(state)
        canResend = true
        requestStyle(.expanded)
    }

    func play(_ game: Game) {
        if current != game { captured = nil }
        if game.isNative {
            // A friend's bubble sets the day, so everyone gets the same quiz even across time zones.
            let day = (self.game?.game == game ? self.game?.day : nil) ?? game.todayKey()
            if quiz?.quiz.day != day { quiz = QuizSession(day: day) }
            current = game
            screen = .playing
            requestStyle(.expanded)
            return
        }
        current = game
        screen = .playing
        if webView.url.map(game.isOwn) != true || loadFailed || loadStalled { reload() }
        requestStyle(.expanded)
    }

    func reload() {
        loadFailed = false
        webView.stopLoading()
        startWatchdog()
        webView.load(URLRequest(url: current.home))
    }

    /// Gives the page 10 seconds to appear before offering to try again.
    private func startWatchdog() {
        pageReady = false
        loadStalled = false
        watchdog?.cancel()
        watchdog = Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, let self, !self.pageReady, !self.loadFailed else { return }
            testLog.notice("load stalled game=\(self.current.rawValue, privacy: .public)")
            self.loadStalled = true
        }
    }

    fileprivate func pageIsReady() {
        pageReady = true
        loadStalled = false
        isLoading = false
        watchdog?.cancel()
    }

    func openInSafari() { openExternally(current.home) }

    func goHome() {
        screen = .home
    }

    func showClub() {
        screen = .club
        requestStyle(.expanded)
    }

    /// Stays in the small drawer, so stickers can be dropped straight onto the chat.
    func showStickers() {
        screen = .stickers
    }

    func showStamps() {
        screen = .stamps
        requestStyle(.expanded)
    }

    func close() {
        screen = hasPlayedThisGame ? .scores : .home
        requestStyle(.compact)
    }

    func send(_ capture: Capture) {
        captured = nil
        sendScore(capture)
    }

    fileprivate func received(sharedText: String, guesses: String? = nil) {
        if var capture = current.parse(sharedText) {
            capture.guesses = guesses
            #if DEBUG
            if capture.guesses == nil, let sample = debugGuesses { capture.guesses = sample }
            #endif
            captured = capture
            testLog.notice("captured game=\(capture.game.rawValue, privacy: .public) day=\(capture.day ?? "-", privacy: .public) score=\(capture.score, privacy: .public) rounds=\(capture.rounds?.map(String.init).joined(separator: ",") ?? "-", privacy: .public) marks=\(capture.marks ?? "-", privacy: .public) guesses=\(capture.guesses ?? "-", privacy: .public)")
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
        default:
            debugGuesses = nil
        }
        if current == .kabloom {
            // Kabloom shares a picture: draw one and send it through the same reader a real one goes through.
            return receivedImage(dataURL: Self.debugResultPicture(text), text: "", guesses: nil)
        }
        let js = "navigator.clipboard.writeText(\(Self.jsString(text))).catch(function(){})"
        webView.evaluateJavaScript(js) { _, _ in }
        // Also parse directly, in case the page isn't loaded or swallows the clipboard call.
        received(sharedText: text)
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
        case .kabloom:
            let n = Int.random(in: 2...8)
            return "Kabloom #46 · \(n)/8\n\(String(repeating: "🟩", count: n))\(n < 8 ? "💥" : "")\(String(repeating: "⬛", count: max(0, 7 - n)))\nkabloom.io"
        }
    }

    /// A stand-in for Kabloom's result picture: its share text's lines drawn on a card.
    static func debugResultPicture(_ text: String) -> String {
        let lines = text.split(separator: "\n").map(String.init).filter { !$0.contains("kabloom.io") }
        let size = CGSize(width: 600, height: 600)
        let png = UIGraphicsImageRenderer(size: size).pngData { ctx in
            UIColor(red: 1, green: 0.93, blue: 0.84, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            for (i, line) in lines.enumerated() {
                let font = UIFont.systemFont(ofSize: i == 0 ? 44 : 40, weight: .bold)
                (line as NSString).draw(at: CGPoint(x: 40, y: 80 + CGFloat(i) * 90), withAttributes: [.font: font, .foregroundColor: UIColor.black])
            }
        }
        return "data:image/png;base64," + png.base64EncodedString()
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
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // Catch each game's own Share / Copy result so we can read the score without scraping the page.
        config.userContentController.addUserScript(WKUserScript(source: Self.shareHookScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(WeakScriptHandler(self), name: "shared")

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
      // Kabloom (and maybe others) share a picture of the result: send it along so the app can read it.
      function reportImage(blob, t) {
        try {
          if (!blob || !/^image\\//.test(blob.type || '') || blob.size > 8000000) return false;
          var r = new FileReader();
          r.onload = function () { try { window.webkit.messageHandlers.shared.postMessage({ text: String(t || ''), image: String(r.result), guesses: guesses() }); } catch (e) {} };
          r.readAsDataURL(blob);
          return true;
        } catch (e) { return false; }
      }
      try {
        if (navigator.clipboard && navigator.clipboard.write) {
          var writeItems = navigator.clipboard.write.bind(navigator.clipboard);
          navigator.clipboard.write = function (items) {
            try {
              (items || []).forEach(function (item) {
                var type = (item.types || []).filter(function (x) { return /^image\\//.test(x); })[0];
                if (type) item.getType(type).then(function (b) { reportImage(b, ''); }).catch(function () {});
              });
            } catch (e) {}
            return writeItems(items);
          };
        }
      } catch (e) {}
      try {
        if (navigator.share) {
          var share = navigator.share.bind(navigator);
          if (navigator.canShare) {
            var canShare = navigator.canShare.bind(navigator);
            // Say yes to a picture on the game sites, so they offer their picture share.
            navigator.canShare = function (d) { try { if (d && d.files && /kabloom/.test(location.hostname)) return true; } catch (e) {} return canShare(d); };
          }
          navigator.share = function (d) {
            var t = [d && d.title, d && d.text, d && d.url].filter(Boolean).join('\\n');
            var pic = d && d.files && d.files.length && reportImage(d.files[0], t);
            // A Kabloom result picture goes straight to the app, which reads the score off it.
            if (pic && /kabloom/.test(location.hostname)) { return Promise.resolve(); }
            if (!pic) report(t);
            // A daily result goes straight to the chat: skip the share sheet that would cover the Send button.
            if (/Final score|krillion|kabloom|globle|contexto/i.test(t)) { return Promise.resolve(); }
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
        if let text = message.body as? String { return received(sharedText: text) }
        guard let body = message.body as? [String: Any] else { return }
        if body["ready"] != nil { return pageIsReady() }
        guard let text = body["text"] as? String else { return }
        let guesses = (body["guesses"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        if let image = body["image"] as? String { return receivedImage(dataURL: image, text: text, guesses: guesses) }
        received(sharedText: text, guesses: guesses)
    }

    /// A picture of the result (Kabloom): read its text on the phone, then parse it like a text share.
    fileprivate func receivedImage(dataURL: String, text: String, guesses: String?) {
        let game = current
        Task { [weak self] in
            let read = await ShareImage.text(dataURL: dataURL)
            guard let self, self.current == game else { return }
            testLog.notice("share image read game=\(game.rawValue, privacy: .public) text=\(read.replacingOccurrences(of: "\n", with: " / "), privacy: .public)")
            let all = ShareImage.combine(shared: text, read: read, game: game)
            if game.parse(all) != nil { self.received(sharedText: all, guesses: guesses) }
            else { self.imageUnreadable = true }
        }
    }
}

extension AppModel: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        // A navigation that was replaced or called off leaves the page as it was.
        let code = (error as NSError).code
        if code == NSURLErrorCancelled { return }
        if code == 102 { return pageIsReady() }   // WebKit: handed off elsewhere (e.g. to Safari)
        watchdog?.cancel()
        loadFailed = true
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        startWatchdog()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pageIsReady()
    }

    /// iOS shut the page down (usually to save memory): load it again rather than leave it blank.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        testLog.notice("page was shut down; loading again")
        if screen == .playing { reload() } else { loadFailed = true }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        loadFailed = false
    }

    // Keep the current game's own site inside the chat; open everything else in Safari.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if let url = action.request.url, action.targetFrame?.isMainFrame ?? true,
           let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
           !current.isOwn(url), action.navigationType == .linkActivated {
            openExternally(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    // Links with target="_blank": load the game's own pages here, others in Safari.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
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

/// Reads the text in a result picture a game shared (Kabloom shares one instead of text).
extension ShareImage {
    static func text(dataURL: String) async -> String {
        guard let comma = dataURL.firstIndex(of: ","),
              let data = Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...])),
              let cg = UIImage(data: data)?.cgImage else { return "" }
        return await withCheckedContinuation { done in
            // Read the results after perform() rather than in a completion handler, so this resumes exactly once.
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = false
                try? VNImageRequestHandler(cgImage: cg).perform([request])
                let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
                done.resume(returning: lines.joined(separator: "\n"))
            }
        }
    }
}
