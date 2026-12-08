import Foundation

/// One chat's game for one daily dive: who has played and what they scored.
struct GameState: Codable, Equatable {
    struct Player: Codable, Equatable, Identifiable {
        var id: String      // the Messages participant id of this device in this chat
        var name: String
        var score: Int      // Krillion points (1 point = 10 m of depth)
        var meters: Int { score * 10 }
    }

    var v = 1
    /// "#70" when the dive number is known, otherwise the local date, e.g. "2026-12-07".
    var day: String
    var players: [Player] = []

    var title: String { day.hasPrefix("#") ? "Krillion \(day)" : "Krillion · \(day)" }

    var ranked: [Player] { players.sorted { $0.score > $1.score } }

    func hasPlayed(_ id: String) -> Bool { players.contains { $0.id == id } }

    func waitingCount(expected: Int) -> Int { max(0, expected - players.count) }

    mutating func record(_ player: Player) {
        if let i = players.firstIndex(where: { $0.id == player.id }) {
            players[i] = player
        } else {
            players.append(player)
        }
    }

    static func dayKey(dive: Int?, date: Date = Date()) -> String {
        if let dive { return "#\(dive)" }
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    // MARK: URL-safe encoding

    func encoded() -> String {
        let data = (try? JSONEncoder().encode(self)) ?? Data()
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init(day: String, players: [Player] = []) {
        self.day = day
        self.players = players
    }

    init?(encoded: String) {
        var b64 = encoded.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64),
              let state = try? JSONDecoder().decode(GameState.self, from: data) else { return nil }
        self = state
    }
}

/// Reads a score out of the text Krillion shares or copies at the end of a dive.
enum ShareParser {
    struct Result: Equatable {
        var dive: Int?
        var score: Int
    }

    static func parse(_ text: String) -> Result? {
        let dive = firstInt(in: text, pattern: #"#\s?(\d{1,5})"#)
        if let points = firstInt(in: text, pattern: #"(\d[\d,]*)\s*(?:pts|points|pt)\b"#) {
            return Result(dive: dive, score: points)
        }
        // Depth instead of points: 1 point = 10 meters.
        if let meters = firstInt(in: text, pattern: #"(\d[\d,]*)\s*m\b"#) {
            return Result(dive: dive, score: meters / 10)
        }
        return nil
    }

    private static func firstInt(in text: String, pattern: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return Int(text[range].replacingOccurrences(of: ",", with: ""))
    }
}
