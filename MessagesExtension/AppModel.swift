import Foundation
import Messages
import WebKit

/// Shared state between the Messages controller and the SwiftUI views.
@MainActor
final class AppModel: NSObject, ObservableObject {
    enum Screen { case home, diving, scores }

    @Published var presentationStyle: MSMessagesAppPresentationStyle = .compact
    @Published var screen: Screen = .home
    @Published var isLoading = false

    /// The game in the bubble that was tapped, if any.
    @Published var game: GameState?
    /// This device's id in the current chat, and how many people are in it (including you).
    @Published var localID = ""
    @Published var chatSize = 2

    /// The score Krillion shared or copied at the end of the dive, waiting to be sent.
    @Published var captured: ShareParser.Result?

    @Published var name: String = UserDefaults.standard.string(forKey: "kc.name") ?? "" {
        didSet { UserDefaults.standard.set(name, forKey: "kc.name") }
    }

    var requestStyle: (MSMessagesAppPresentationStyle) -> Void = { _ in }
    var sendScore: (ShareParser.Result) -> Void = { _ in }
    var openExternally: (URL) -> Void = { _ in }

    var hasPlayedThisGame: Bool { game?.hasPlayed(localID) ?? false }
    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Player" : String(trimmed.prefix(20))
    }

    /// One web view for the whole session, so a dive survives switching between compact and expanded.
    lazy var webView: WKWebView = makeWebView()
    private var loadingObservation: NSKeyValueObservation?

    func showGame(_ state: GameState?) {
        game = state
        captured = nil
        screen = hasPlayedThisGame ? .scores : .home
    }

    func dive() {
        screen = .diving
        if webView.url == nil { webView.load(URLRequest(url: KrillionLink.home)) }
        requestStyle(.expanded)
    }

    func close() {
        screen = hasPlayedThisGame ? .scores : .home
        requestStyle(.compact)
    }

    func send(_ result: ShareParser.Result) {
        captured = nil
        sendScore(result)
    }

    fileprivate func received(sharedText: String) {
        if let result = ShareParser.parse(sharedText) { captured = result }
    }

    private func makeWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // Catch Krillion's own Share / Copy result so we can read the score without scraping the page.
        config.userContentController.addUserScript(WKUserScript(source: Self.shareHookScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(WeakScriptHandler(self), name: "shared")

        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        view.navigationDelegate = self
        view.uiDelegate = self
        view.isOpaque = false
        view.backgroundColor = UIColor(red: 0.03, green: 0.09, blue: 0.18, alpha: 1)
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
          navigator.share = function (d) { report([d && d.title, d && d.text, d && d.url].filter(Boolean).join('\\n')); return share(d); };
        }
      } catch (e) {}
      document.addEventListener('copy', function () {
        setTimeout(function () { report(String(window.getSelection())); }, 0);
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
    // Keep krillion.io inside the chat; open everything else (merch, other games) in Safari.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if let url = action.request.url, action.targetFrame?.isMainFrame ?? true,
           let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
           !KrillionLink.isKrillion(url), action.navigationType == .linkActivated {
            openExternally(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    // Links with target="_blank": load Krillion pages here, others in Safari.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            if KrillionLink.isKrillion(url) { webView.load(URLRequest(url: url)) } else { openExternally(url) }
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
