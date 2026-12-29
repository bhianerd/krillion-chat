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
        case .globle: return "🧭"
        case .framed: return "🎬"
        case .contexto: return "📚"
        case .popquiz: return "📝"
        case .dles: return "🧩"
        }
    }

    /// `dles` is any of the daily games listed on dles.aukspot.com, picked when you play (see `Dle`). Always last.
    case krillion, maptap, kabloom, popquiz, globle, framed, contexto, dles

    /// Our own game, played right in the app (no website).
    var isNative: Bool { self == .popquiz }

    var id: String { rawValue }

    var name: String {
        switch self {
        case .krillion: return "Krillion"
        case .maptap: return "MapTap"
        case .kabloom: return "Kabloom"
        case .globle: return "Globle"
        case .framed: return "Framed"
        case .contexto: return "Contexto"
        case .popquiz: return "Pop Quiz"
        case .dles: return "Dles"
        }
    }

    var host: String {
        switch self {
        case .krillion: return "krillion.io"
        case .maptap: return "maptap.gg"
        case .kabloom: return "kabloom.io"
        case .globle: return "globle-game.com"
        case .framed: return "framed.wtf"
        case .contexto: return "contexto.me"
        case .popquiz: return ""
        case .dles: return Dle.directoryHost
        }
    }

    /// Contexto picks a language from the phone unless told; scores are read in English.
    var home: URL { isNative ? URL(string: "about:blank")! : URL(string: "https://\(host)/\(self == .contexto ? "en/" : "")")! }

    var tagline: String {
        switch self {
        case .krillion: return "Dive deep"
        case .maptap: return "Tap the map"
        case .kabloom: return "Quick trivia blasts"
        case .globle: return "Find the country"
        case .framed: return "Name the movie"
        case .contexto: return "Find the word"
        case .popquiz: return "Kindergarten to PhD"
        case .dles: return "Pick any of 800+ daily games"
        }
    }

    /// Past tense for "Abs ___ Krillion #70".
    var playedVerb: String {
        switch self {
        case .krillion: return "dove into"
        case .maptap: return "mapped"
        case .kabloom: return "blasted through"
        case .globle: return "searched"
        case .framed: return "watched"
        case .contexto: return "puzzled out"
        case .popquiz: return "aced"
        case .dles: return "played"
        }
    }

    /// Games waiting on their creators' OK (1.6.2). They're hidden everywhere; empty this set to bring them back.
    static let comingSoon: Set<Game> = [.globle, .framed, .contexto]
    var isComingSoon: Bool { Self.comingSoon.contains(self) }
    /// The games the app shows, in order.
    static var playable: [Game] { allCases.filter { !$0.isComingSoon } }

    /// In the guessing games, fewer guesses is better.
    var higherIsBetter: Bool { ![.globle, .framed, .contexto].contains(self) }

    /// Days you need to have played before the game opens. Zero means from the start.
    var unlockDays: Int {
        switch self {
        case .krillion, .maptap, .kabloom, .dles: return 0
        case .popquiz: return 7
        case .globle: return 14
        case .framed: return 21
        case .contexto: return 28
        }
    }

    /// Added to Contexto's guesses when the player gave up, so it ranks last.
    static let gaveUp = 1000
    /// Framed allows six guesses; this is a miss.
    static let framedMiss = 7

    /// Didn't get it at all. Nobody wins with one of these.
    func isMiss(_ score: Int) -> Bool {
        switch self {
        case .framed: return score >= Self.framedMiss
        case .contexto: return score >= Self.gaveUp
        default: return false
        }
    }

    /// Krillion points as meters (10 m a point), without trapping on an absurd typed-in or decoded score.
    private static func meters(_ points: Int) -> String {
        let (m, overflow) = points.multipliedReportingOverflow(by: 10)
        return (overflow ? (points < 0 ? Int.min : Int.max) : m).formatted()
    }

    private func guesses(_ n: Int) -> String { "\(n) guess\(n == 1 ? "" : "es")" }

    /// Highest possible score, when the game has one (checks typed-in scores).
    var maxScore: Int? {
        switch self {
        case .krillion: return nil
        case .maptap: return 1000
        case .kabloom: return 12   // the number of questions changes
        case .globle: return 250
        case .framed: return Self.framedMiss
        case .contexto: return Self.gaveUp - 1
        case .popquiz, .dles: return nil
        }
    }

    /// The score as shown to people: depth, points or correct answers.
    /// `outOf` is how many questions Kabloom had that day, when known.
    func format(_ score: Int, outOf: Int? = nil) -> String {
        switch self {
        case .krillion: return "\(Self.meters(score)) m"
        case .maptap: return "\(score.formatted()) pts"
        case .kabloom: return outOf.map { "\(score)/\($0)" } ?? "\(score) right"
        case .globle: return guesses(score)
        case .framed: return isMiss(score) ? "missed" : "\(score) of 6"
        case .contexto: return isMiss(score) ? "gave up" : guesses(score)
        case .popquiz: return "\(score.formatted()) pts"
        case .dles: return score.formatted()   // a dle game formats its own (GameState.format)
        }
    }

    /// What the game's own share button is called on its results, for the how-to hint.
    var shareButtonHint: String {
        switch self {
        case .krillion: return "Share or Copy under your dive log"
        case .maptap: return "Share your score after round 5"
        case .kabloom: return "Share on your results"
        case .globle: return "Share on your statistics"
        case .framed: return "SHARE under the answer"
        case .contexto: return "Share under your results"
        case .popquiz: return "Send on your report card"
        case .dles: return "or Copy on your results"
        }
    }

    /// "Got it! 664 points"
    func gotIt(_ score: Int, outOf: Int? = nil) -> String {
        switch self {
        case .krillion: return "Got it! \(Self.meters(score)) m deep"
        case .maptap: return "Got it! \(score.formatted()) points"
        case .kabloom: return "Got it! \(score) \(outOf.map { "out of \($0)" } ?? "right")"
        case .popquiz: return "Got it! \(score.formatted()) points"
        case .dles: return "Got it! \(score.formatted())"
        case .globle, .framed, .contexto:
            return isMiss(score) ? "Got it! \(self == .framed ? "Missed" : "Gave up on") this one" : "Got it! Solved in \(guesses(score))"
        }
    }

    var manualPrompt: String {
        switch self {
        case .krillion: return "Points (e.g. 375)"
        case .maptap: return "Final score (0–1000)"
        case .kabloom: return "Correct answers"
        case .globle, .contexto: return "Guesses (e.g. 12)"
        case .framed: return "Guesses (1–6, or 7 for a miss)"
        case .popquiz: return "Points"
        case .dles: return "Your score or guesses"
        }
    }

    var tint: Color {
        switch self {
        case .krillion: return Color(red: 1.00, green: 0.66, blue: 0.75)
        case .maptap: return Color(red: 0.60, green: 0.84, blue: 0.98)
        case .kabloom: return Color(red: 1.00, green: 0.74, blue: 0.55)
        case .globle: return Color(red: 0.72, green: 0.88, blue: 0.62)
        case .framed: return Color(red: 0.80, green: 0.76, blue: 0.96)
        case .contexto: return Color(red: 0.98, green: 0.84, blue: 0.52)
        case .popquiz: return Color(red: 0.60, green: 0.86, blue: 0.80)
        case .dles: return Color(red: 0.98, green: 0.72, blue: 0.86)
        }
    }

    var wash: [Color] {
        switch self {
        case .krillion: return [Color(red: 1.00, green: 0.90, blue: 0.93), Color(red: 1.00, green: 0.80, blue: 0.86)]
        case .maptap: return [Color(red: 0.88, green: 0.96, blue: 1.00), Color(red: 0.82, green: 0.95, blue: 0.88)]
        case .kabloom: return [Color(red: 1.00, green: 0.93, blue: 0.84), Color(red: 0.92, green: 0.86, blue: 1.00)]
        case .globle: return [Color(red: 0.94, green: 0.98, blue: 0.86), Color(red: 0.82, green: 0.94, blue: 0.80)]
        case .framed: return [Color(red: 0.94, green: 0.92, blue: 1.00), Color(red: 0.86, green: 0.88, blue: 0.98)]
        case .contexto: return [Color(red: 1.00, green: 0.96, blue: 0.85), Color(red: 1.00, green: 0.88, blue: 0.78)]
        case .popquiz: return [Color(red: 0.88, green: 0.97, blue: 0.93), Color(red: 1.00, green: 0.95, blue: 0.80)]
        case .dles: return [Color(red: 1.00, green: 0.92, blue: 0.96), Color(red: 0.86, green: 0.94, blue: 1.00)]
        }
    }

    func isOwn(_ url: URL) -> Bool {
        guard !isNative, let h = url.host?.lowercased() else { return false }
        // Dles: the list and whichever game was picked from it all stay in the app.
        if self == .dles { return ["http", "https"].contains(url.scheme?.lowercased() ?? "") }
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
        // Krillion's puzzle changes at midnight in New York, wherever the player is.
        if self == .krillion { f.timeZone = TimeZone(identifier: "America/New_York") }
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
        case .globle: return ShareParser.globle(text)
        case .framed: return ShareParser.framed(text)
        case .contexto: return ShareParser.contexto(text)
        case .popquiz, .dles: return nil   // a dle needs to know which one: ShareParser.dle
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
    /// Dles: which game it was, and how its score reads.
    var dle: Dle? = nil

    /// "Worldle", "Krillion"
    var name: String { dle?.n ?? game.name }
    func format() -> String { dle.map { $0.format(score) } ?? game.format(score, outOf: outOf) }
    var gotIt: String { dle.map { $0.gotIt(score) } ?? game.gotIt(score, outOf: outOf) }
}

/// A compact list of guesses: "Tokyo~120|Lima~2300" (MapTap: place, km off) or
/// "dolphin~10|Mars~40" (Krillion: answer, points) or "Ring~12667|—~-1" (Kabloom: answer, how many
/// others said it; -1 is the question the climb ended on, "—" when time ran out).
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

    /// "12.7k", "940": how many others said a Kabloom answer, short enough for a chip.
    static func short(_ n: Int) -> String {
        guard n >= 1000 else { return "\(n)" }
        let k = (Double(n) / 100).rounded() / 10
        return (k == k.rounded() ? "\(Int(k))" : "\(k)") + "k"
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
        case .contexto: return n == 0 ? "\(g.place), found it" : "\(g.place), number \(n + 1)"
        case .kabloom:
            if n < 0 { return g.place == "—" ? "time ran out" : "\(g.place), out" }
            return "\(g.place), \(n.formatted()) others said it"
        case .popquiz: return g.place == "pass" ? "hall pass" : "\(g.place), \(n == 1 ? "right" : "wrong")"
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
        /// MapTap guesses (see `Guesses`). Shown only to players who have played too.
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
    /// The calendar day of a numbered puzzle ("2026-12-11"), so a score typed in for that day
    /// ("2026-12-11") and a shared one ("#149") land in the same game. Missing in old bubbles.
    var date: String?
    var players: [Player] = []
    /// This week's club leaderboard, carried along so everyone's copy catches up.
    var club: Club?
    /// Dles: which of them this is. Two dles on the same day are two different games.
    var dle: Dle?

    var title: String {
        guard let dle else { return game.title(day: day) }
        return day.hasPrefix("#") ? "\(dle.n) \(day)" : "\(dle.n) · \(Game.shortDay(day))"
    }

    /// "Worldle", "Krillion"
    var name: String { dle?.n ?? game.name }

    /// Which way scores go. A dle's comes from its share ("3/6" guesses, or points).
    var higherIsBetter: Bool { game == .dles ? !(dle?.lowerIsBetter ?? false) : game.higherIsBetter }
    func isMiss(_ score: Int) -> Bool { dle?.isMiss(score) ?? game.isMiss(score) }
    func format(_ score: Int, outOf: Int? = nil) -> String { dle.map { $0.format(score) } ?? game.format(score, outOf: outOf) }

    /// The day as the leaderboard and stamps file it: a dle's address goes with it, so Wordle and Worldle stay apart
    /// and one game named two ways ("NYT Wordle", "Wordle") is still one.
    var boardDay: String { dle.map { "\($0.id) \(day)" } ?? day }

    /// Best score first; ties keep the order people played in.
    var ranked: [Player] {
        players.enumerated().sorted { a, b in
            if a.element.score != b.element.score {
                return higherIsBetter ? a.element.score > b.element.score : a.element.score < b.element.score
            }
            return a.offset < b.offset
        }.map(\.element)
    }

    var winners: [Player] {
        guard let top = ranked.first?.score, !isMiss(top) else { return [] }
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
        // Contexto's numbers are counts of each colour, not rounds.
        guard game != .contexto else { return [] }
        let all = players.compactMap(\.rounds)
        guard let n = all.map(\.count).max(), n > 0 else { return [] }
        return (0..<n).map { i in
            let vals = all.compactMap { i < $0.count ? $0[i] : nil }
            return (higherIsBetter ? vals.max() : vals.min()) ?? 0
        }
    }

    /// Players whose guesses never reached the bubble while someone else's did: they shared a result
    /// (it has its emoji) but no answers came with it. Almost always a friend on an older app:
    /// before 1.3 (build 9) Krillion answers couldn't be read. A typed-in score has no emoji, so it isn't listed.
    var missingGuesses: [Player] {
        guard players.contains(where: { $0.guesses != nil }) else { return [] }
        return players.filter { $0.guesses == nil && !($0.marks ?? "").isEmpty }
    }

    func hasPlayed(_ id: String) -> Bool { players.contains { $0.id == id } }

    /// Guesses are only for people who have played this game: no spoilers for anyone still to play.
    func canSeeGuesses(_ viewer: String) -> Bool { hasPlayed(viewer) }

    /// No name typed yet (you'd be "Player" to everyone), so ask before a score goes out.
    static func needsName(_ typed: String) -> Bool { typed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// "Abs", "Abs and Sam", "Abs, Sam and Kim", "Abs, Sam, Kim and 2 more": everyone who has played, in order.
    static func nameList(_ names: [String], limit: Int = 4) -> String {
        guard names.count > 1 else { return names.first ?? "" }
        if names.count > limit { return names.prefix(limit - 1).joined(separator: ", ") + " and \(names.count - limit + 1) more" }
        return names.dropLast().joined(separator: ", ") + " and " + names.last!
    }

    func waitingCount(expected: Int) -> Int { max(0, expected - players.count) }

    /// Adds a player's score. Their first score for the day is the one that counts.
    mutating func record(_ player: Player) {
        if !hasPlayed(player.id) { players.append(player) }
    }

    init(game: Game, day: String, players: [Player] = [], dle: Dle? = nil) {
        self.game = game
        self.day = day
        self.players = players
        self.dle = dle
    }

    // Version 1 bubbles (Krillion Chat build 1) have no `game`: they are Krillion games.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        v = try c.decodeIfPresent(Int.self, forKey: .v) ?? 1
        game = try c.decodeIfPresent(Game.self, forKey: .game) ?? .krillion
        day = try c.decode(String.self, forKey: .day)
        date = try c.decodeIfPresent(String.self, forKey: .date)
        players = try c.decodeIfPresent([Player].self, forKey: .players) ?? []
        club = try? c.decodeIfPresent(Club.self, forKey: .club)
        dle = try? c.decodeIfPresent(Dle.self, forKey: .dle)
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

    /// Kabloom's own shares: "Kabloom #46 · 6/8" over rows like 🟩🟩💥⬛ (💥 is the miss that ended that try,
    /// 🔥 a right answer that "burned" one a later question needed),
    /// or "Kabloom #46 · 5 of 8 · kabloom.io". The number of questions changes, so any up to 12 is fine.
    /// The text has to mention Kabloom so other games' shares never count.
    static func kabloom(_ text: String) -> Capture? {
        guard text.range(of: "kabloom", options: .caseInsensitive) != nil else { return nil }
        let number = firstInt(text, #"#\s?(\d{1,5})"#)
        let day = number.map { "#\($0)" } ?? isoDate(in: text)
        let good: Set<Character> = ["✅", "🟩", "🔥"], bad: Set<Character> = ["❌", "🟥", "💥", "⬛", "⬜"]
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

    /// Globle's own share:
    ///
    ///     🌎 Dec 10, 2026 🌍
    ///     🔥 3 | Avg. Guesses: 7.5
    ///     🟨🟧🟥🟩 = 4              ("-- = --" if today's isn't finished)
    ///
    ///     https://globle-game.com
    ///     #globle
    static func globle(_ text: String) -> Capture? {
        guard text.range(of: "globle", options: .caseInsensitive) != nil,
              let m = match(text, #"([🟥🟧🟨🟩⬜][🟥🟧🟨🟩⬜\s]*)=\s*(\d{1,3})\b"#), let n = Int(m.groups[1]), n > 0 else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MMM d, yyyy"
        let date = match(text, #"\b([A-Z][a-z]{2} \d{1,2}, \d{4})"#).flatMap { f.date(from: $0.groups[0]) }
        f.dateFormat = "yyyy-MM-dd"
        let marks = m.groups[0].filter { !$0.isWhitespace }
        return Capture(game: .globle, day: date.map(f.string(from:)), score: n, marks: String(marks.suffix(shownGuesses)))
    }

    /// Framed's own share: "Framed #1735\n🎥 🟥 🟥 🟩 ⬛ ⬛ ⬛\n\nhttps://framed.wtf". A miss is six 🟥.
    /// Its other games say "Framed - One Frame Challenge #…", so they're ignored.
    static func framed(_ text: String) -> Capture? {
        guard let m = match(text, #"Framed #(\d{1,5})\s*🎥\s*([🟥🟩⬛\s]+)"#) else { return nil }
        let marks = m.groups[1].filter { !$0.isWhitespace }
        guard marks.count == 6 else { return nil }
        let hit = marks.firstIndex(of: "🟩").map { marks.distance(from: marks.startIndex, to: $0) + 1 }
        guard hit != nil || marks.allSatisfy({ $0 == "🟥" }) else { return nil }
        return Capture(game: .framed, day: "#\(m.groups[0])", score: hit ?? Game.framedMiss, marks: marks)
    }

    /// Contexto's own share, with the puzzle's date. Unlimited games have no date, so they're ignored.
    ///
    ///     I played contexto.me 12/10/2026 and got it in 45 guesses and 2 hints.
    ///
    ///     🟩🟩 5
    ///     🟨🟨🟨 8
    ///     🟥🟥🟥🟥 32
    static func contexto(_ text: String) -> Capture? {
        guard let m = match(text, #"contexto\.me (\d{1,2})/(\d{1,2})/(\d{4}) (and got it|but I gave up) in (\d{1,4}) guess"#),
              let month = Int(m.groups[0]), let date = Int(m.groups[1]), let n = Int(m.groups[4]), (1...12).contains(month) else { return nil }
        let counts = ["🟩", "🟨", "🟥"].compactMap { firstInt(text, "\($0) (\\d{1,4})") ?? 0 }
        return Capture(game: .contexto, day: String(format: "%@-%02d-%02d", m.groups[2], month, date),
                       score: m.groups[3].lowercased().hasPrefix("but") ? Game.gaveUp + n : n, rounds: counts, marks: "🟩🟨🟥")
    }

    /// How many of Globle's guesses a bubble carries.
    private static let shownGuesses = 10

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

/// The game page used to stay full height under the keyboard. iOS then scrolled the page to show
/// the focused answer box while the game's own code scrolled it back, so on some phones the page
/// jumped up and down and the box never appeared (Kabloom, Dec 17). Now the page ends above it.
enum KeyboardRoom {
    /// Points of our view (from its bottom) hidden by a keyboard whose top edge is at
    /// `keyboardTop` in our coordinates. 0 when it's off screen, below us, or not really there.
    static func overlap(viewHeight: CGFloat, keyboardTop: CGFloat, keyboardHeight: CGFloat) -> CGFloat {
        guard keyboardHeight > 0, viewHeight > 0, keyboardTop.isFinite else { return 0 }
        return min(max(0, viewHeight - keyboardTop), viewHeight * 0.8)
    }
}
