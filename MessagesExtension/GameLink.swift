import Foundation

enum GameLink {
    /// The link carried by a chat bubble. It opens the game's site for friends without the app,
    /// and the `kc` parameter holds the game and scores for those with it.
    static func url(for state: GameState) -> URL {
        var parts = URLComponents(url: state.game.home, resolvingAgainstBaseURL: false)!
        parts.queryItems = [URLQueryItem(name: "kc", value: state.encoded())]
        return parts.url!
    }

    /// Reads any of our bubbles, including Krillion Chat's original krillion.io ones.
    static func state(from url: URL) -> GameState? {
        guard let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "kc" })?.value else { return nil }
        return GameState(encoded: value)
    }
}
