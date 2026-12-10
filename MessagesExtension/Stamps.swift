import Foundation

/// The achievements in the stamp book.
enum Stamp: String, Codable, CaseIterable, Identifiable {
    case firstSplash, hatTrick, weeklyRegular, clubChampion, tripleThreat, globetrotter, oneInAKrillion, deepDiver
    case cleanSweep, comebackKid, socialButterfly, neverGaveUp, nightOwl, earlyBird, photoFinish, copycat

    var id: String { rawValue }

    private var info: (title: String, hint: String, emoji: String) {
        switch self {
        case .firstSplash: return ("First Splash", "Send your first game", "💦")
        case .hatTrick: return ("Hat Trick", "Play 3 days in a row", "🎩")
        case .weeklyRegular: return ("Weekly Regular", "Play 7 days in a row", "📅")
        case .clubChampion: return ("Club Champion", "Win a week's leaderboard", "👑")
        case .tripleThreat: return ("Triple Threat", "Play all three games in a day", "🤹")
        case .globetrotter: return ("Globetrotter", "Score 900 or more in MapTap", "🌍")
        case .oneInAKrillion: return ("One in a Krillion", "Find a 🌟 in Krillion", "🌟")
        case .deepDiver: return ("Deep Diver", "Get three 🏮 or 🌟 in one dive", "🤿")
        case .cleanSweep: return ("Clean Sweep", "Get every Kabloom question right", "🧹")
        case .comebackKid: return ("Comeback Kid", "Win the day after coming last", "🪃")
        case .socialButterfly: return ("Social Butterfly", "Play in 3 different chats", "🦋")
        case .neverGaveUp: return ("Never Gave Up", "Get one right after 3 wrong tries", "🧗")
        case .nightOwl: return ("Night Owl", "Play after midnight", "🦉")
        case .earlyBird: return ("Early Bird", "Play before 7 in the morning", "🐤")
        case .photoFinish: return ("Photo Finish", "Win by 5 points or fewer", "📸")
        case .copycat: return ("Copycat", "Get the same score as a friend", "🐱")
        }
    }
    var title: String { info.title }
    var hint: String { info.hint }
    var emoji: String { info.emoji }
}

/// This device's stamps and the games they're worked out from. Kept in the app's own storage, so it
/// lasts through updates (but not through deleting the app).
struct StampBook {
    /// One game played in one chat.
    struct Play: Codable {
        var chat: String, game: Game, day: String
        /// The local day it was sent, "2026-12-10". Missing for games only seen in an old bubble.
        var date: String?
        var won: Bool?
        var last: Bool?
    }

    struct Saved: Codable {
        var earned: [String: Date] = [:]
        var order: [String] = []
        var plays: [Play] = []
    }

    var defaults: UserDefaults = .standard
    var calendar: Calendar = .current
    var now: () -> Date = Date.init
    private static let key = "stamps.v1"

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults; self.calendar = calendar; self.now = now
    }

    func load() -> Saved {
        defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
    }

    private func save(_ saved: Saved) {
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: Self.key) }
    }

    var earned: [Stamp: Date] {
        Dictionary(uniqueKeysWithValues: load().earned.compactMap { k, v in Stamp(rawValue: k).map { ($0, v) } })
    }

    /// "5🎩": how many stamps, and the newest one. Travels with your score.
    var tag: String? {
        let saved = load()
        guard let newest = saved.order.last.flatMap(Stamp.init(rawValue:)) else { return nil }
        return "\(saved.order.count)\(newest.emoji)"
    }

    // MARK: Earning

    /// You just sent a game. Returns any new stamps.
    func played(_ state: GameState, me: String, chat: String, finished: Bool) -> [Stamp] {
        update { saved, win in
            let i = Self.index(state, chat, &saved)
            if saved.plays[i].date == nil { saved.plays[i].date = dayID(now()) }
            let hour = calendar.component(.hour, from: now())
            if hour < 4 { win(.nightOwl) } else if hour < 7 { win(.earlyBird) }
            look(at: state, me: me, finished: finished, play: &saved.plays[i], win: win)
        }
    }

    /// You opened a bubble. Only games you've played count.
    func saw(_ state: GameState, me: String, chat: String, finished: Bool) -> [Stamp] {
        guard state.hasPlayed(me) else { return [] }
        return update { saved, win in
            let i = Self.index(state, chat, &saved)
            look(at: state, me: me, finished: finished, play: &saved.plays[i], win: win)
        }
    }

    func wonTheWeek() -> [Stamp] { update { _, win in win(.clubChampion) } }

    private func look(at state: GameState, me: String, finished: Bool, play: inout Play, win: (Stamp) -> Void) {
        guard let mine = state.players.first(where: { $0.id == me }) else { return }
        win(.firstSplash)
        let marks = mine.markList
        switch state.game {
        case .maptap:
            if mine.score >= 900 { win(.globetrotter) }
        case .krillion:
            if marks.contains("🌟") { win(.oneInAKrillion) }
            if marks.filter({ $0 == "🌟" || $0 == "🏮" }).count >= 3 { win(.deepDiver) }
            if Guesses.decode(mine.guesses).contains(where: { ($0.km ?? 0) > 0 && $0.tries.count >= 3 }) { win(.neverGaveUp) }
        case .kabloom:
            if let max = Game.kabloom.maxScore, mine.score >= max, !marks.contains("❌") { win(.cleanSweep) }
        }
        guard finished, state.players.count > 1 else { return }
        let others = state.players.filter { $0.id != me }
        let won = state.winners.contains { $0.id == me }
        play.won = won
        play.last = !won && state.ranked.last?.score == mine.score
        if others.contains(where: { $0.score == mine.score }) { win(.copycat) }
        // Kabloom scores are always close, so they don't count.
        if won, state.game != .kabloom, let next = others.map({ abs($0.score - mine.score) }).min(), (1...5).contains(next) { win(.photoFinish) }
    }

    private func update(_ change: (inout Saved, (Stamp) -> Void) -> Void) -> [Stamp] {
        var saved = load()
        var won: [Stamp] = []
        change(&saved) { won.append($0) }
        won += overall(saved.plays)
        let fresh = Stamp.allCases.filter { won.contains($0) && saved.earned[$0.rawValue] == nil }
        for s in fresh { saved.earned[s.rawValue] = now(); saved.order.append(s.rawValue) }
        if saved.plays.count > 200 { saved.plays.removeFirst(saved.plays.count - 200) }
        save(saved)
        return fresh
    }

    /// Stamps that come from several games together.
    private func overall(_ plays: [Play]) -> [Stamp] {
        var won: [Stamp] = []
        let days = Set(plays.compactMap(\.date))
        let best = days.map { streak(endingAt: $0, days) }.max() ?? 0
        if best >= 3 { won.append(.hatTrick) }
        if best >= 7 { won.append(.weeklyRegular) }
        if days.contains(where: { d in Set(plays.filter { $0.date == d }.map(\.game)).count == Game.allCases.count }) { won.append(.tripleThreat) }
        if Set(plays.map(\.chat)).count >= 3 { won.append(.socialButterfly) }
        if plays.contains(where: { p in
            guard p.won == true, let d = p.date, let before = dayBefore(d) else { return false }
            return plays.contains { $0.chat == p.chat && $0.date == before && $0.last == true }
        }) { won.append(.comebackKid) }
        return won
    }

    private func streak(endingAt day: String, _ days: Set<String>) -> Int {
        var n = 0, d: String? = day
        while let x = d, days.contains(x) { n += 1; d = dayBefore(x) }
        return n
    }

    private static func index(_ state: GameState, _ chat: String, _ saved: inout Saved) -> Int {
        if let i = saved.plays.firstIndex(where: { $0.chat == chat && $0.game == state.game && $0.day == state.day }) { return i }
        saved.plays.append(Play(chat: chat, game: state.game, day: state.day))
        return saved.plays.count - 1
    }

    private var formatter: DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return f
    }
    private func dayID(_ d: Date) -> String { formatter.string(from: d) }
    private func dayBefore(_ s: String) -> String? {
        formatter.date(from: s).flatMap { calendar.date(byAdding: .day, value: -1, to: $0) }.map(dayID)
    }
}
