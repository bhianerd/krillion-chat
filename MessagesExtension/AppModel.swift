import Foundation
import Messages
import WebKit
import os

/// Plain-text events the scripted simulator test reads back (no screenshots needed).
let testLog = Logger(subsystem: "com.bhianerd.krillionchat", category: "events")

/// Shared state between the Messages controller and the SwiftUI views.
@MainActor
final class AppModel: NSObject, ObservableObject {
    enum Screen { case home, playing, scores }

    @Published var presentationStyle: MSMessagesAppPresentationStyle = .compact
    @Published var screen: Screen = .home
    @Published var isLoading = false
    /// Set when the game's site can't be reached, so the page shows a friendly retry card.
    @Published var loadFailed = false

    /// The game in the bubble that was tapped, if any.
    @Published var game: GameState?
    /// The game being played right now (the site loaded in the web view).
    @Published var current: Game = .krillion
    /// This device's id in the current chat, and how many people are in it (including you).
    @Published var deviceID = ""
    @Published var chatSize = 2

    /// The score the game shared or copied at the end of a round, waiting to be sent.
    @Published var captured: Capture?

    @Published var name: String = UserDefaults.standard.string(forKey: "kc.name") ?? "" {
        didSet { UserDefaults.standard.set(name, forKey: "kc.name") }
    }

    #if DEBUG
    /// Debug only: act as a second person in the chat, so one simulator can play both sides.
    @Published var debugFriend = false {
        didSet { captured = nil }
    }
    static let debugFriendID = "00000000-0000-0000-0000-00000000F00D"
    static let debugFriendName = "Sam"
    #endif

    var requestStyle: (MSMessagesAppPresentationStyle) -> Void = { _ in }
    var sendScore: (Capture) -> Void = { _ in }
    var openExternally: (URL) -> Void = { _ in }

    var localID: String {
        #if DEBUG
        if debugFriend { return Self.debugFriendID }
        #endif
        return deviceID
    }

    var hasPlayedThisGame: Bool { game?.hasPlayed(localID) ?? false }
    var displayName: String {
        #if DEBUG
        if debugFriend { return Self.debugFriendName }
        #endif
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Player" : String(trimmed.prefix(20))
    }

    /// One web view for the whole session, so a round survives switching between compact and expanded.
    lazy var webView: WKWebView = makeWebView()
    private var loadingObservation: NSKeyValueObservation?

    func showGame(_ state: GameState?) {
        game = state
        if let state { current = state.game }
        captured = nil
        screen = hasPlayedThisGame ? .scores : .home
    }

    func play(_ game: Game) {
        if current != game { captured = nil }
        current = game
        screen = .playing
        if webView.url.map(game.isOwn) != true || loadFailed { reload() }
        requestStyle(.expanded)
    }

    func reload() {
        loadFailed = false
        webView.load(URLRequest(url: current.home))
    }

    func goHome() {
        screen = .home
    }

    func close() {
        screen = hasPlayedThisGame ? .scores : .home
        requestStyle(.compact)
    }

    func send(_ capture: Capture) {
        captured = nil
        sendScore(capture)
    }

    fileprivate func received(sharedText: String) {
        if let capture = current.parse(sharedText) {
            captured = capture
            testLog.notice("captured game=\(capture.game.rawValue, privacy: .public) day=\(capture.day ?? "-", privacy: .public) score=\(capture.score, privacy: .public) rounds=\(capture.rounds?.map(String.init).joined(separator: ",") ?? "-", privacy: .public) marks=\(capture.marks ?? "-", privacy: .public)")
        }
    }

    #if DEBUG
    /// Debug only: pretend the game's Share button was tapped, by copying a sample result through
    /// the page's own clipboard API, so it goes through the same hook as a real share.
    func debugFakeShare() {
        let text = sampleShare(for: current)
        let js = "navigator.clipboard.writeText(\(Self.jsString(text))).catch(function(){})"
        webView.evaluateJavaScript(js) { _, _ in }
        // Also parse directly, in case the page isn't loaded or swallows the clipboard call.
        received(sharedText: text)
    }

    func sampleShare(for game: Game) -> String {
        switch game {
        case .krillion:
            let tiers = (0..<7).map { _ in ["🟦", "🟩", "🟨", "🟪", "🟥"].randomElement()! }.joined()
            return "Krillion #146 🦐\n\(Int.random(in: 120...480))\n\n\(tiers)\n\nhttps://krillion.io"
        case .maptap:
            // A real MapTap share (Abs's, December 8), dated today; "Sam" gets a second one.
            if debugFriend { return "www.maptap.gg \(Game.maptap.todayKey())\n92🎯 55😐 71🙂 88🤩 60😬\nFinal score: 712" }
            return "www.maptap.gg \(Game.maptap.todayKey())\n85💫 68🙂 65😐 80🤗 47😨\nFinal score: 664"
        case .kabloom:
            let n = Int.random(in: 2...7)
            return "Kabloom \(Game.kabloom.todayKey()) 🌋\n\(String(repeating: "✅", count: n))\(String(repeating: "❌", count: 7 - n))\n\(n)/7 kabloom.io"
        }
    }

    private static func jsString(_ s: String) -> String {
        let data = try? JSONSerialization.data(withJSONObject: [s])
        let array = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return "\(array)[0]"
    }
    #endif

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
        view.backgroundColor = UIColor(red: 1.0, green: 0.97, blue: 0.96, alpha: 1)
        #if DEBUG
        if #available(iOS 16.4, *) { view.isInspectable = true }
        #endif
        loadingObservation = view.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
            let loading = view.isLoading
            Task { @MainActor in self?.isLoading = loading }
        }
        return view
    }

    private static let shareHookScript = """
    (function () {
      if (window.__kcHooked) return; window.__kcHooked = true;
      function report(t) { try { if (t) window.webkit.messageHandlers.shared.postMessage(String(t)); } catch (e) {} }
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
            if (/Final score|krillion|kabloom/i.test(t)) { return Promise.resolve(); }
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
        guard let text = message.body as? String else { return }
        received(sharedText: text)
    }
}

extension AppModel: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { loadFailed = true }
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
