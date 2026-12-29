import Foundation

/// The achievements: each one is a meme, and earning it unlocks that sticker.
/// A name is also its picture's file name in Stickers/.
enum Stamp: String, Codable, CaseIterable, Identifiable {
    case whimsy, avocado
    case cooked, mogged, crashedOut, cortisol, lockedIn, bedRotting, noCap, glazing, unc
    case yolo, adulting, onFleek, cantEven, rawr, pumpkin, ermahgerd, squadGoals, keepCalm

    enum Edition: String, CaseIterable, Identifiable {
        case starter, genZ, millennial
        var id: String { rawValue }
        var title: String {
            switch self {
            case .starter: return "Starters"
            case .genZ: return "Gen Z Edition"
            case .millennial: return "Millennial Edition"
            }
        }
        var tag: String {
            switch self {
            case .starter: return "STARTER"
            case .genZ: return "GEN Z"
            case .millennial: return "MILLENNIAL"
            }
        }
        var stamps: [Stamp] { Stamp.allCases.filter { $0.edition == self } }
    }

    var id: String { rawValue }

    var edition: Edition {
        switch self {
        case .whimsy, .avocado: return .starter
        case .cooked, .mogged, .crashedOut, .cortisol, .lockedIn, .bedRotting, .noCap, .glazing, .unc: return .genZ
        case .yolo, .adulting, .onFleek, .cantEven, .rawr, .pumpkin, .ermahgerd, .squadGoals, .keepCalm: return .millennial
        }
    }

    private var info: (title: String, hint: String, emoji: String) {
        switch self {
        case .whimsy: return ("Whimsy mode", "Yours from the start", "✨")
        case .avocado: return ("Avocado toast", "Yours from the start", "🥑")
        case .cooked: return ("I'm cooked", "Come last in a game", "🍳")
        case .mogged: return ("Mogged", "Win a week's leaderboard", "👑")
        case .crashedOut: return ("Crashed out", "Krillion: miss after 3 wrong tries", "🌋")
        case .cortisol: return ("Cortisol spike", "Win MapTap or Krillion by 5 points or fewer", "📈")
        case .lockedIn: return ("Locked in", "Play 7 days in a row", "🎧")
        case .bedRotting: return ("Bed rotting", "Come back after skipping 3 days", "🛏️")
        case .noCap: return ("No cap", "Get a perfect score, or guess it first try", "🧢")
        case .glazing: return ("Stop glazing", "Win 3 days in a row", "🍩")
        case .unc: return ("Unc behavior", "Play before 7 in the morning", "👓")
        case .yolo: return ("YOLO", "Krillion: right after 3 wrong tries", "🪂")
        case .adulting: return ("Adulting is hard", "Play every day, Monday to Friday", "👔")
        case .onFleek: return ("On fleek", "Score 900 or more in MapTap", "💅")
        case .cantEven: return ("I can't even", "Score zero, or miss completely", "🛋️")
        case .rawr: return ("Rawr XD", "Play after midnight", "🖤")
        case .pumpkin: return ("Pumpkin spice everything", "Play 3 different games in one day", "🎃")
        case .ermahgerd: return ("Ermahgerd", "Find a 🌟 in Krillion", "🤩")
        case .squadGoals: return ("Squad goals", "Play a game with 4 or more people", "😎")
        case .keepCalm: return ("Keep calm and play on", "Play again after 3 losses in a row", "🧘")
        }
    }
    var title: String { info.title }
    var hint: String { info.hint }
    var emoji: String { info.emoji }

    /// Version 1.2's stamps that became memes.
    fileprivate static let renamed = [
        "clubChampion": "mogged", "weeklyRegular": "lockedIn", "tripleThreat": "pumpkin", "globetrotter": "onFleek",
        "oneInAKrillion": "ermahgerd", "cleanSweep": "noCap", "neverGaveUp": "yolo", "nightOwl": "rawr",
        "earlyBird": "unc", "photoFinish": "cortisol",
    ]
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
        /// Every day a game was sent, for unlocking games. Missing before 1.4.
        var days: [String]?
    }

    var defaults: UserDefaults = .standard
    var calendar: Calendar = .current
    var now: () -> Date = Date.init
    private static let key = "stamps.v1"

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults; self.calendar = calendar; self.now = now
    }

    func load() -> Saved {
        var saved = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
        for (old, new) in Stamp.renamed {
            guard let date = saved.earned.removeValue(forKey: old) else { continue }
            saved.earned[new] = saved.earned[new] ?? date
            saved.order = saved.order.map { $0 == old ? new : $0 }
        }
        saved.earned = saved.earned.filter { Stamp(rawValue: $0.key) != nil }
        saved.order = saved.order.filter { saved.earned[$0] != nil }
        return saved
    }

    private func save(_ saved: Saved) {
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: Self.key) }
    }

    /// Everything unlocked, starters included.
    var earned: [Stamp: Date] {
        var all = Dictionary(uniqueKeysWithValues: load().earned.compactMap { k, v in Stamp(rawValue: k).map { ($0, v) } })
        for s in Stamp.Edition.starter.stamps { all[s] = .distantPast }
        return all
    }

    /// Different days played, however many games in each.
    var daysPlayed: Int { Self.days(load()).count }

    private static func days(_ saved: Saved) -> [String] {
        Array(Set((saved.days ?? []) + saved.plays.compactMap(\.date))).sorted().suffix(400)
    }

    /// "5🍳": how many stamps, and the newest one. Travels with your score.
    var tag: String? {
        let saved = load()
        guard let newest = saved.order.last.flatMap(Stamp.init(rawValue:)) else { return nil }
        return "\(saved.order.count + Stamp.Edition.starter.stamps.count)\(newest.emoji)"
    }

    // MARK: Earning

    /// You just sent a game. Returns any new stamps.
    func played(_ state: GameState, me: String, chat: String, finished: Bool) -> [Stamp] {
        update { saved, win in
            let i = Self.index(state, chat, &saved)
            if saved.plays[i].date == nil {   // sending the same game again doesn't count
                saved.plays[i].date = dayID(now())
                saved.days = Self.days(saved)
                let hour = calendar.component(.hour, from: now())
                if hour < 4 { win(.rawr) } else if hour < 7 { win(.unc) }
                let before = saved.plays.indices.filter { $0 != i }.compactMap { saved.plays[$0].won }.suffix(3)
                if before.count == 3, !before.contains(true) { win(.keepCalm) }
            }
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

    func wonTheWeek() -> [Stamp] { update { _, win in win(.mogged) } }

    private func look(at state: GameState, me: String, finished: Bool, play: inout Play, win: (Stamp) -> Void) {
        guard let mine = state.players.first(where: { $0.id == me }) else { return }
        if mine.score == 0 || state.game.isMiss(mine.score) { win(.cantEven) }
        if state.players.count >= 4 { win(.squadGoals) }
        switch state.game {
        case .maptap:
            if mine.score >= 900 { win(.onFleek) }
            if let perfect = state.game.maxScore, mine.score >= perfect { win(.noCap) }
        case .krillion:
            if mine.markList.contains("🌟") { win(.ermahgerd) }
            for g in Guesses.decode(mine.guesses) {
                // A miss shows its last wrong try as the answer.
                if (g.km ?? 0) > 0 { if g.tries.count >= 3 { win(.yolo) } }
                else if g.tries.count + (g.place == "—" ? 0 : 1) >= 3 { win(.crashedOut) }
            }
        case .kabloom:
            if let total = mine.outOf, mine.score == total { win(.noCap) }
        case .globle, .framed, .contexto:
            if mine.score == 1 { win(.noCap) }
        case .popquiz:
            // Straight A's and the PhD bonus.
            if mine.marks == "AAAAA★" { win(.noCap) }
        }
        guard finished, state.players.count > 1 else { return }
        let others = state.players.filter { $0.id != me }
        let won = state.winners.contains { $0.id == me }
        play.won = won
        play.last = !won && state.ranked.last?.score == mine.score && state.ranked.first?.score != mine.score
        if play.last == true { win(.cooked) }
        // Scores in the other games are often this close, so they don't count.
        if won, [.maptap, .krillion].contains(state.game), let next = others.map({ mine.score - $0.score }).min(), (1...5).contains(next) { win(.cortisol) }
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
        if best >= 7 { won.append(.lockedIn) }
        let winDays = Set(plays.filter { $0.won == true }.compactMap(\.date))
        if winDays.contains(where: { streak(endingAt: $0, winDays) >= 3 }) { won.append(.glazing) }
        if days.contains(where: { d in Set(plays.filter { $0.date == d }.map(\.game)).count >= 3 }) { won.append(.pumpkin) }
        // Five days up to a Friday is Monday to Friday.
        if days.contains(where: { d in
            guard let date = formatter.date(from: d), calendar.component(.weekday, from: date) == 6 else { return false }
            return streak(endingAt: d, days) >= 5
        }) { won.append(.adulting) }
        let dates = days.sorted().compactMap { formatter.date(from: $0) }
        if zip(dates, dates.dropFirst()).contains(where: { (calendar.dateComponents([.day], from: $0, to: $1).day ?? 0) >= 4 }) { won.append(.bedRotting) }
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
