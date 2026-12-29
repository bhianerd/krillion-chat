import Foundation

enum GameLink {
    /// The link carried by a chat bubble. It opens the game's site for friends without the app,
    /// and the `kc` parameter holds the game and scores for those with it.
    static func url(for state: GameState) -> URL {
        let full = link(state)
        guard full.absoluteString.count > maxLength else { return full }
        // Too long for Messages: drop the wrong tries, then the guesses. The scores always fit.
        var short = state
        for i in short.players.indices { short.players[i].guesses = short.players[i].guesses.map(Guesses.withoutTries) }
        let trimmed = link(short)
        guard trimmed.absoluteString.count > maxLength else { return trimmed }
        for i in short.players.indices { short.players[i].guesses = nil }
        return link(short)
    }

    /// Messages allows 5,000 characters.
    private static let maxLength = 4_800

    private static func link(_ state: GameState) -> URL {
        // A dle's bubble opens that dle for friends without the app.
        var parts = URLComponents(url: state.dle?.url ?? state.game.home, resolvingAgainstBaseURL: false)!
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
