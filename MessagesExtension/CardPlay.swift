import Foundation

/// A card someone played on a friend, carried in its bubble: who owes what to whom, and whether
/// it's done. Every update goes back into the same bubble.
struct CardPlay: Codable, Equatable {
    var v = 1
    /// Ties every update of one card to the same bubble.
    var key: String
    /// Index into `Card.deck`.
    var card: Int
    /// Whoever played it: Messages participant id, and their name in the app.
    var by: String
    var name: String
    /// The friend who owes the favor, as the player named them. Messages never tells apps who's who.
    var to: String
    var done: Bool
    /// A reply card the friend answered with.
    var reply: Int?

    init(key: String = String(UUID().uuidString.prefix(8)).lowercased(), card: Int, by: String, name: String, to: String, done: Bool = false, reply: Int? = nil) {
        self.key = key; self.card = card; self.by = by; self.name = name
        self.to = CardPlay.clean(to); self.done = done; self.reply = reply
    }

    static func clean(_ name: String) -> String { String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20)) }

    func isMine(_ id: String) -> Bool { by == id }

    /// "Abs, Sam owes you". The tasks say "you" for whoever played the card, so the line names them.
    var line: String { name.isEmpty || name == GameState.unnamed ? "\(to) owes you" : "\(name), \(to) owes you" }

    /// What the bubble's caption says now.
    var headline: String {
        if done { return "\(to) did it!" }
        if let reply { return "\(to) replied: \(Card.deck[reply].title)" }
        return line
    }

    /// Finishing can't be undone by a late reply, and only a real reply card counts.
    func finished() -> CardPlay { var p = self; p.done = true; return p }
    func replying(_ id: Int) -> CardPlay {
        guard !done, Card.deck.indices.contains(id), Card.deck[id].reply else { return self }
        var p = self; p.reply = id; return p
    }

    // MARK: The bubble's link

    /// Where the bubble goes for friends without the app.
    #if TESTER_LOG
    private static let home = URL(string: "https://testflight.apple.com/join/b6vMuWU6")!
    #else
    private static let home = URL(string: "https://daily-doodle-club.vercel.app")!
    #endif

    var url: URL {
        let data = (try? JSONEncoder().encode(self)) ?? Data()
        let value = data.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
        var c = URLComponents(url: Self.home, resolvingAgainstBaseURL: false)!
        c.queryItems = [URLQueryItem(name: "card", value: value)]
        return c.url!
    }

    /// Reads a card bubble. A card this version doesn't know (from a newer app) is left alone.
    static func from(_ url: URL) -> CardPlay? {
        guard let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "card" })?.value else { return nil }
        var b64 = value.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64), let play = try? JSONDecoder().decode(CardPlay.self, from: data),
              Card.deck.indices.contains(play.card), !Card.deck[play.card].reply, !play.to.isEmpty,
              play.reply.map({ Card.deck.indices.contains($0) && Card.deck[$0].reply }) ?? true else { return nil }
        return play
    }
}
