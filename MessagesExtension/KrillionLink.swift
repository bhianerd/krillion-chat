import Foundation

enum KrillionLink {
    static let host = "krillion.io"
    static let home = URL(string: "https://krillion.io/")!

    static func isKrillion(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        return host == self.host || host.hasSuffix("." + self.host)
    }

    /// The link carried by a chat bubble. It opens today's dive for friends without the app,
    /// and the `kc` parameter holds the game's scores for those with it.
    static func url(for state: GameState) -> URL {
        var parts = URLComponents(url: home, resolvingAgainstBaseURL: false)!
        parts.queryItems = [URLQueryItem(name: "kc", value: state.encoded())]
        return parts.url!
    }

    static func state(from url: URL) -> GameState? {
        guard let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "kc" })?.value else { return nil }
        return GameState(encoded: value)
    }
}
