import Foundation
import SwiftUI

/// The daily games the club can play. Each one runs on its own website inside the app.
enum Game: String, Codable, CaseIterable, Identifiable {
    /// A one-glyph badge for tight spots (the leaderboard).
    var emoji: String {
        switch self {
        case .krillion: return "🦐"
        case .maptap: return "🌍"
        case .kabloom: return "🌋"
        }
    }

    case krillion, maptap, kabloom

    var id: String { rawValue }

    var name: String {
        switch self {
        case .krillion: return "Krillion"
        case .maptap: return "MapTap"
        case .kabloom: return "Kabloom"
        }
    }

    var host: String {
        switch self {
        case .krillion: return "krillion.io"
        case .maptap: return "maptap.gg"
        case .kabloom: return "kabloom.io"
        }
    }

    var home: URL { URL(string: "https://\(host)/")! }

    var tagline: String {
        switch self {
        case .krillion: return "Dive deep"
        case .maptap: return "Tap the map"
        case .kabloom: return "Quick trivia blasts"
        }
    }

    /// Past tense for "Abs ___ Krillion #70".
    var playedVerb: String {
        switch self {
        case .krillion: return "dove into"
        case .maptap: return "mapped"
        case .kabloom: return "blasted through"
        }
    }

    /// Every game here ranks higher scores first today, but the rule is per game.
    var higherIsBetter: Bool { true }

    /// Highest possible score, when the game has one (checks typed-in scores).
    var maxScore: Int? {
        switch self {
        case .krillion: return nil
        case .maptap: return 1000
        case .kabloom: return 12   // the number of questions changes
        }
    }

    /// The score as shown to people: depth, points or correct answers.
    /// `outOf` is how many questions Kabloom had that day, when known.
    func format(_ score: Int, outOf: Int? = nil) -> String {
        switch self {
        case .krillion: return "\((score * 10).formatted()) m"
        case .maptap: return "\(score.formatted()) pts"
        case .kabloom: return outOf.map { "\(score)/\($0)" } ?? "\(score) right"
        }
    }

    /// What the game's own share button is called on its results, for the how-to hint.
    var shareButtonHint: String {
        switch self {
        case .krillion: return "Share or Copy under your dive log"
        case .maptap: return "Share your score after round 5"
        case .kabloom: return "Share on your results"
        }
    }

    /// "Got it! 664 points"
    func gotIt(_ score: Int, outOf: Int? = nil) -> String {
        switch self {
        case .krillion: return "Got it! \((score * 10).formatted()) m deep"
        case .maptap: return "Got it! \(score.formatted()) points"
        case .kabloom: return "Got it! \(score) \(outOf.map { "out of \($0)" } ?? "right")"
        }
    }

    var manualPrompt: String {
        switch self {
        case .krillion: return "Points (e.g. 375)"
        case .maptap: return "Final score (0–1000)"
        case .kabloom: return "Correct answers"
        }
    }

    var tint: Color {
        switch self {
        case .krillion: return Color(red: 1.00, green: 0.66, blue: 0.75)
        case .maptap: return Color(red: 0.60, green: 0.84, blue: 0.98)
        case .kabloom: return Color(red: 1.00, green: 0.74, blue: 0.55)
        }
    }

    var wash: [Color] {
        switch self {
        case .krillion: return [Color(red: 1.00, green: 0.90, blue: 0.93), Color(red: 1.00, green: 0.80, blue: 0.86)]
        case .maptap: return [Color(red: 0.88, green: 0.96, blue: 1.00), Color(red: 0.82, green: 0.95, blue: 0.88)]
        case .kabloom: return [Color(red: 1.00, green: 0.93, blue: 0.84), Color(red: 0.92, green: 0.86, blue: 1.00)]
        }
    }

    func isOwn(_ url: URL) -> Bool {
        guard let h = url.host?.lowercased() else { return false }
        return h == host || h.hasSuffix("." + host)
    }

    /// "Krillion #70", "MapTap · Dec 7", "Kabloom #12"
    func title(day: String) -> String {
        if day.hasPrefix("#") { return "\(name) \(day)" }
        return "\(name) · \(Self.shortDay(day))"
    }

    /// The day key used when a score is typed in by hand.
    func todayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        // MapTap shares "December 7"; the others use an ISO date when there's no puzzle number.
        f.dateFormat = self == .maptap ? "MMMM d" : "yyyy-MM-dd"
        return f.string(from: date)
    }

    /// "December 7" -> "Dec 7", "2026-12-07" -> "Dec 7"
    static func shortDay(_ day: String) -> String {
        let iso = DateFormatter()
        iso.locale = Locale(identifier: "en_US_POSIX")
        iso.dateFormat = "yyyy-MM-dd"
        if let d = iso.date(from: day) {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "MMM d"
            return f.string(from: d)
        }
        let parts = day.split(separator: " ")
        guard parts.count == 2 else { return day }
        return "\(parts[0].prefix(3)) \(parts[1])"
    }

    func parse(_ text: String) -> Capture? {
        switch self {
        case .krillion: return ShareParser.krillion(text)
        case .maptap: return ShareParser.maptap(text)
        case .kabloom: return ShareParser.kabloom(text)
        }
    }
}

/// A score read from a game's share text (or typed in), waiting to be sent.
struct Capture: Equatable {
    var game: Game
    var day: String?        // nil for a typed-in score
    var score: Int
    var rounds: [Int]? = nil
    /// Each round's emoji, in order: MapTap "💫🙂😐🤗😨", Krillion's tier creatures "🫧🐟🦑…", Kabloom's ✅/❌.
    var marks: String? = nil
    /// MapTap: each round's city and km off, "Tokyo~120|Lima~2300".
    /// Krillion: each round's answer and its points, "dolphin~10|Mars~40".
    var guesses: String? = nil
    /// Kabloom: how many questions there were.
    var outOf: Int? = nil
}

/// A compact list of guesses: "Tokyo~120|Lima~2300" (MapTap: place, km off) or
/// "dolphin~10|Mars~40" (Krillion: answer, points).
enum Guesses {
    static let maxLength = 200

    static func encode(_ items: [(place: String, km: Int?)]) -> String? {
        let parts = items.prefix(8).map { item -> String in
            let place = String(item.place.replacingOccurrences(of: "|", with: "/").replacingOccurrences(of: "~", with: "-").prefix(18))
                .trimmingCharacters(in: .whitespaces)
            return item.km.map { "\(place)~\($0)" } ?? place
        }
        let joined = parts.joined(separator: "|")
        return joined.isEmpty ? nil : String(joined.prefix(maxLength))
    }

    /// "Saturn~60~Whale~Shark": the guess, its number, then any wrong tries (Krillion only).
    typealias Guess = (place: String, km: Int?, tries: [String])

    static func decode(_ s: String?) -> [Guess] {
        guard let s, !s.isEmpty else { return [] }
        return s.split(separator: "|").map { part in
            let bits = part.split(separator: "~", omittingEmptySubsequences: false).map(String.init)
            return (bits[0], bits.count > 1 ? Int(bits[1]) : nil, bits.dropFirst(2).filter { !$0.isEmpty })
        }
    }

    /// The same guesses without the wrong tries, for when a bubble's link gets too long.
    static func withoutTries(_ s: String) -> String {
        s.split(separator: "|").map { $0.split(separator: "~").prefix(2).joined(separator: "~") }.joined(separator: "|")
    }

    /// "Tokyo · 120 km"
    static func label(_ g: Guess, game: Game = .maptap) -> String {
        guard let n = g.km else { return g.place }
        switch game {
        case .krillion:
            let tried = g.tries.isEmpty ? "" : "tried \(g.tries.joined(separator: ", ")), then "
            if n == 0 { return g.place == "—" ? "\(tried)missed" : "\(tried)\(g.place), missed" }
            return "\(tried)\(g.place) · +\(n)"
        default: return n == 0 ? "\(g.place) · spot on" : "\(g.place) · \(n.formatted()) km"
        }
    }
}

/// One chat's game for one day: which game, who has played and what they scored.
struct GameState: Codable, Equatable {
    struct Player: Codable, Equatable, Identifiable {
        var id: String      // the Messages participant id of this device in this chat
        var name: String
        var score: Int      // Krillion points, MapTap final score, Kabloom correct answers
        var rounds: [Int]?
        /// Each round's emoji as one short string (keeps the bubble's link small). Missing in old bubbles.
        var marks: String?
        /// MapTap guesses (see `Guesses`). Shown only once everyone has played.
        var guesses: String?
        /// Kabloom: how many questions there were that day.
        var outOf: Int?
        /// Stamp count and newest stamp, "5🎩".
        var stamps: String?

        /// The emoji one by one.
        var markList: [String] { (marks ?? "").map(String.init) }
    }

    var v = 2
    var game: Game = .krillion
    /// "#70" when the game has a number, otherwise a date ("December 7" or "2026-12-07").
    var day: String
    var players: [Player] = []
    /// This week's club leaderboard, carried along so everyone's copy catches up.
    var club: Club?

    var title: String { game.title(day: day) }

    /// Best score first; ties keep the order people played in.
    var ranked: [Player] {
        players.enumerated().sorted { a, b in
            if a.element.score != b.element.score {
                return game.higherIsBetter ? a.element.score > b.element.score : a.element.score < b.element.score
            }
            return a.offset < b.offset
        }.map(\.element)
    }

    var winners: [Player] {
        guard let top = ranked.first?.score else { return [] }
        return ranked.filter { $0.score == top }
    }

    var winnerLine: String {
        let names = winners.map(\.name)
        switch names.count {
        case 0: return title
        case 1: return "\(names[0]) wins \(title)"
        default: return "\(names.dropLast().joined(separator: ", ")) and \(names.last!) tie \(title)"
        }
    }

    /// The best score in each round across players (MapTap's numbered rounds), for highlighting.
    var bestPerRound: [Int] {
        let all = players.compactMap(\.rounds)
        guard let n = all.map(\.count).max(), n > 0 else { return [] }
        return (0..<n).map { i in
            let vals = all.compactMap { i < $0.count ? $0[i] : nil }
            return (game.higherIsBetter ? vals.max() : vals.min()) ?? 0
        }
    }

    func hasPlayed(_ id: String) -> Bool { players.contains { $0.id == id } }

    func waitingCount(expected: Int) -> Int { max(0, expected - players.count) }

    /// Adds a player's score. Their first score for the day is the one that counts.
    mutating func record(_ player: Player) {
        if !hasPlayed(player.id) { players.append(player) }
    }

    init(game: Game, day: String, players: [Player] = []) {
        self.game = game
        self.day = day
        self.players = players
    }

    // Version 1 bubbles (Krillion Chat build 1) have no `game`: they are Krillion games.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        v = try c.decodeIfPresent(Int.self, forKey: .v) ?? 1
        game = try c.decodeIfPresent(Game.self, forKey: .game) ?? .krillion
        day = try c.decode(String.self, forKey: .day)
        players = try c.decodeIfPresent([Player].self, forKey: .players) ?? []
        club = try? c.decodeIfPresent(Club.self, forKey: .club)
    }

    // MARK: URL-safe encoding

    func encoded() -> String {
        let data = (try? JSONEncoder().encode(self)) ?? Data()
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(encoded: String) {
        var b64 = encoded.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64),
              let state = try? JSONDecoder().decode(GameState.self, from: data) else { return nil }
        self = state
    }
}

/// Reads scores out of the text each game shares or copies at the end of a round.
enum ShareParser {
    /// Krillion's daily share (from krillion.io's own share code):
    ///
    ///     Krillion #146 🦐
    ///     375
    ///
    ///     🫧🐟🦑🫧🤡🐟🌟            (one tier emoji per round: 🫧 🤡 🐟 🦑 🏮 🌟, ⬛ = miss)
    ///
    ///     https://krillion.io        (only with the "share link" setting)
    ///
    /// The number is points (1 point = 10 m of depth). Archive ("Krillion ⟲ #12"), Shuffle and
    /// Unlimited shares are not the daily dive, so they're ignored.
    static func krillion(_ text: String) -> Capture? {
        if let m = match(text, #"Krillion\s+#\s?(\d{1,5})[^\n]*\n[ \t]*([\d,]+)[ \t]*(pts|points|m)?\b"#),
           let dive = Int(m.groups[0]), var score = Int(m.groups[1].replacingOccurrences(of: ",", with: "")) {
            if m.groups.count > 2, m.groups[2].lowercased() == "m" { score /= 10 }
            // The row of coloured squares after the score: one per prompt.
            let after = String(text[m.range.upperBound...])
            let row = after.split(separator: "\n").map { emojiOnly(String($0)) }
                .first { !$0.isEmpty && $0.count <= 12 && $0.count == $0.filter { $0.unicodeScalars.first!.properties.isEmoji }.count }
            return Capture(game: .krillion, day: "#\(dive)", score: score, marks: row)
        }
        // Older or hand-written shares: "375 pts" or "3,750 m" somewhere, with an optional "#70".
        guard text.range(of: "krillion", options: .caseInsensitive) != nil,
              text.range(of: #"Krillion\s*(⟲|Shuffle|∞)"#, options: .regularExpression) == nil else { return nil }
        let day = firstInt(text, #"#\s?(\d{1,5})"#).map { "#\($0)" }
        if let points = firstInt(text, #"(\d[\d,]*)\s*(?:pts|points|pt)\b"#) {
            return Capture(game: .krillion, day: day, score: points)
        }
        if let meters = firstInt(text, #"(\d[\d,]*)\s*m\b"#) {
            return Capture(game: .krillion, day: day, score: meters / 10)
        }
        return nil
    }

    private static let months = "January|February|March|April|May|June|July|August|September|October|November|December"

    /// MapTap's daily share (format worked out for MapTap Chat):
    ///
    ///     www.maptap.gg December 7
    ///     93🎉 81👍 64😐 99🔥 40😬
    ///     Final score: 812
    ///
    /// Player-made and Best Of maps have no date, so they're ignored.
    static func maptap(_ text: String) -> Capture? {
        guard let scoreMatch = match(text, #"Final score:\s*(\d+)"#),
              let score = Int(scoreMatch.groups[0]) else { return nil }
        guard let dateMatch = match(text, "(\(months))\\s+(\\d{1,2})\\b"),
              dateMatch.range.lowerBound < scoreMatch.range.lowerBound,
              let dayNumber = Int(dateMatch.groups[1]), (1...31).contains(dayNumber) else { return nil }
        let month = dateMatch.groups[0].prefix(1).uppercased() + dateMatch.groups[0].dropFirst().lowercased()
        let between = String(text[dateMatch.range.upperBound..<scoreMatch.range.lowerBound])
        // "85💫 68🙂 65😐 80🤗 47😨": a number, then its emoji.
        let pairs = allMatches(between, #"(\d{1,3})([^\d\s,.]+)"#)
        let rounds = pairs.compactMap { Int($0[0]) }
        let marks = pairs.map { emojiOnly($0[1]) }.joined()
        let ok = rounds.count == 5
        return Capture(game: .maptap, day: "\(month) \(dayNumber)", score: score,
                       rounds: ok ? rounds : nil, marks: ok && !marks.isEmpty ? marks : nil)
    }

    /// Kabloom's own shares: "Kabloom #46 · 6/8" over rows like 🟩🟩💥⬛ (💥 is the miss that ended that try),
    /// or "Kabloom #46 · 5 of 8 · kabloom.io". The number of questions changes, so any up to 12 is fine.
    /// The text has to mention Kabloom so other games' shares never count.
    static func kabloom(_ text: String) -> Capture? {
        guard text.range(of: "kabloom", options: .caseInsensitive) != nil else { return nil }
        let number = firstInt(text, #"#\s?(\d{1,5})"#)
        let day = number.map { "#\($0)" } ?? isoDate(in: text)
        let good: Set<Character> = ["✅", "🟩"], bad: Set<Character> = ["❌", "🟥", "💥", "⬛", "⬜"]
        // Each try is a line of marks; the best one counts.
        let rows: [String] = text.split(whereSeparator: \.isNewline).map { line in
            String(line.filter { good.contains($0) || bad.contains($0) })
        }.filter { (3...12).contains($0.count) }
        func right(_ row: String) -> Int { row.filter { good.contains($0) }.count }
        let best = rows.max { right($0) < right($1) }

        // Not part of a date like 12/10/2026.
        if let m = match(text, #"(?<![\d/.,])(\d{1,2})\s*(?:/|out of|of)\s*(\d{1,2})(?![\d/])"#),
           let n = Int(m.groups[0]), let total = Int(m.groups[1]), (1...12).contains(total), n <= total {
            return Capture(game: .kabloom, day: day, score: n, marks: best?.count == total ? best : nil, outOf: total)
        }
        if let best { return Capture(game: .kabloom, day: day, score: right(best), marks: best, outOf: best.count) }
        return nil
    }

    /// Keeps only emoji (drops letters, digits and spaces), e.g. " 💫 " -> "💫".
    static func emojiOnly(_ s: String) -> String {
        String(s.filter { ch in
            guard let first = ch.unicodeScalars.first else { return false }
            return first.properties.isEmoji && (first.value > 0x238C || ch.unicodeScalars.count > 1)
        })
    }

    private static func allMatches(_ text: String, _ pattern: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { m in
            (1..<m.numberOfRanges).compactMap { Range(m.range(at: $0), in: text).map { String(text[$0]) } }
        }
    }

    private static func isoDate(in text: String) -> String? {
        guard let m = match(text, #"(\d{4}-\d{2}-\d{2})"#) else { return nil }
        return m.groups[0]
    }

    private static func firstInt(_ text: String, _ pattern: String) -> Int? {
        guard let m = match(text, pattern) else { return nil }
        return Int(m.groups[0].replacingOccurrences(of: ",", with: ""))
    }

    private static func match(_ text: String, _ pattern: String) -> (range: Range<String.Index>, groups: [String])? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let whole = Range(m.range, in: text) else { return nil }
        let groups = (1..<m.numberOfRanges).compactMap { Range(m.range(at: $0), in: text).map { String(text[$0]) } }
        return (whole, groups)
    }

    private static func allInts(_ text: String, _ pattern: String) -> [Int] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range(at: 1), in: text).flatMap { Int(text[$0]) }
        }
    }
}
