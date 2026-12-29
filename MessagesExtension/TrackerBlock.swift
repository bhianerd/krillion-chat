import WebKit

/// Keeps ad networks and analytics from loading inside the game sites, so nobody is tracked across apps and websites.
/// The games themselves, and their sign-in, still load.
@MainActor
enum TrackerBlock {
    nonisolated static let domains = [
        // Google ads and analytics (not its sign-in or fonts)
        "googletagmanager.com", "google-analytics.com", "analytics.google.com", "doubleclick.net", "googlesyndication.com",
        "googleadservices.com", "googletagservices.com", "adservice.google.com", "adtrafficquality.google", "2mdn.net",
        // Ad networks and exchanges
        "nitropay.com", "playwire.com", "intergient.com", "mediavine.com", "raptive.com", "adthrive.com", "ezoic.net", "ezojs.com",
        "freestar.com", "freestar.io", "venatusmedia.com", "fuseplatform.net", "publift.com", "snigelweb.com",
        "amazon-adsystem.com", "adnxs.com", "rubiconproject.com", "pubmatic.com", "criteo.com", "criteo.net", "openx.net",
        "casalemedia.com", "indexww.com", "taboola.com", "outbrain.com", "3lift.com", "sharethrough.com", "smartadserver.com",
        "adsrvr.org", "media.net", "gumgum.com", "yieldmo.com", "sovrn.com", "lijit.com", "teads.tv", "bidswitch.net",
        "33across.com", "onetag-sys.com", "adform.net", "moatads.com", "doubleverify.com", "adsafeprotected.com",
        "id5-sync.com", "liadm.com", "crwdcntrl.net", "rlcdn.com", "bluekai.com", "demdex.net", "everesttech.net", "agkn.com",
        "vntsm.com", "vntsm.io", "script.ac", "ad-delivery.net", "azerion.com", "atmtd.com", "rapidedge.io", "clean.gg",
        "inmobi.com", "btloader.com", "confiant-integrations.net", "privacymanager.io", "nit.ro", "scalibur.io",
        // Analytics that follow people around
        "facebook.net", "ads-twitter.com", "analytics.twitter.com", "analytics.tiktok.com", "bat.bing.com", "clarity.ms",
        "hotjar.com", "scorecardresearch.com", "quantserve.com", "quantcount.com", "mixpanel.com", "amplitude.com",
        "fullstory.com", "segment.com", "segment.io",
    ]

    /// WebKit's rule format: block these wherever they load from inside a game's page.
    nonisolated static var rules: String {
        let list: [[String: Any]] = domains.map { domain in
            let host = domain.replacingOccurrences(of: ".", with: "\\.")
            return ["trigger": ["url-filter": "^https?://([^/]+\\.)?\(host)[:/]", "load-type": ["third-party"]],
                    "action": ["type": "block"]]
        }
        let data = try! JSONSerialization.data(withJSONObject: list)
        return String(decoding: data, as: UTF8.self)
    }

    private static var compiled: WKContentRuleList?

    /// Turns the blocking on for a web view. False if WebKit couldn't, so the page shouldn't load.
    static func start(in view: WKWebView) async -> Bool {
        if compiled == nil {
            compiled = try? await WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "trackers", encodedContentRuleList: rules)
        }
        guard let compiled else { return false }
        view.configuration.userContentController.remove(compiled)
        view.configuration.userContentController.add(compiled)
        return true
    }
}
