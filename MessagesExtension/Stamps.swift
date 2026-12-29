import Foundation

/// The achievements: each one is a meme, and earning it unlocks that sticker.
/// A name is also its picture's file name in Stickers/.
enum Stamp: String, Codable, CaseIterable, Identifiable {
    case whimsy, avocado
    case cooked, mogged, crashedOut, cortisol, lockedIn, bedRotting, noCap, glazing, unc
    case yolo, adulting, onFleek, cantEven, rawr, pumpkin, ermahgerd, squadGoals, keepCalm
    // 1.6: one edition per newer game. Gen Alpha is Pop Quiz, Gen X Globle, Boomer Framed, Old Internet Contexto.
    case sixSeven, aura, isThisReal, brainrot, letHimCook, detention, npc, mid, sigma
    case asIf, talkToTheHand, totallyRad, whatever, daBomb, latchkey
    case groovy, farOut, backInMyDay, okBoomer, digIt, riseAndShine
    case pwned, epicFail, ftw, lolwut, brb, leet

    enum Edition: String, CaseIterable, Identifiable {
        case starter, genZ, millennial, genAlpha, genX, boomer, oldInternet
        var id: String { rawValue }
        var title: String {
            switch self {
            case .starter: return "Starters"
            case .genZ: return "Gen Z Edition"
            case .millennial: return "Millennial Edition"
            case .genAlpha: return "Gen Alpha Edition"
            case .genX: return "Gen X Edition"
            case .boomer: return "Boomer Edition"
            case .oldInternet: return "Old Internet Edition"
            }
        }
        /// The sticker drawer's tab.
        var shortTitle: String {
            switch self {
            case .starter: return "Starters"
            case .genZ: return "Gen Z"
            case .millennial: return "Millennial"
            case .genAlpha: return "Gen Alpha"
            case .genX: return "Gen X"
            case .boomer: return "Boomer"
            case .oldInternet: return "Old Internet"
            }
        }
        /// The game whose stamps these are, for the newer editions.
        var game: Game? {
            switch self {
            case .genAlpha: return .popquiz
            case .genX: return .globle
            case .boomer: return .framed
            case .oldInternet: return .contexto
            default: return nil
            }
        }
        var tag: String {
            switch self {
            case .starter: return "STARTER"
            case .genZ: return "GEN Z"
            case .millennial: return "MILLENNIAL"
            case .genAlpha: return "GEN ALPHA"
            case .genX: return "GEN X"
            case .boomer: return "BOOMER"
            case .oldInternet: return "OLD WEB"
            }
        }
        var stamps: [Stamp] { Stamp.allCases.filter { $0.edition == self } }
        /// Editions shown in the book and the drawer: none for a game that's coming soon.
        static var shown: [Edition] { allCases.filter { $0.game?.isComingSoon != true } }
    }

    var id: String { rawValue }

    /// The stamps you can collect right now.
    static var shown: [Stamp] { allCases.filter { $0.edition.game?.isComingSoon != true } }

    var edition: Edition {
        switch self {
        case .whimsy, .avocado: return .starter
        case .cooked, .mogged, .crashedOut, .cortisol, .lockedIn, .bedRotting, .noCap, .glazing, .unc: return .genZ
        case .yolo, .adulting, .onFleek, .cantEven, .rawr, .pumpkin, .ermahgerd, .squadGoals, .keepCalm: return .millennial
        case .sixSeven, .aura, .isThisReal, .brainrot, .letHimCook, .detention, .npc, .mid, .sigma: return .genAlpha
        case .asIf, .talkToTheHand, .totallyRad, .whatever, .daBomb, .latchkey: return .genX
        case .groovy, .farOut, .backInMyDay, .okBoomer, .digIt, .riseAndShine: return .boomer
        case .pwned, .epicFail, .ftw, .lolwut, .brb, .leet: return .oldInternet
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
        case .sixSeven: return ("Six seven", "Pop Quiz: a score ending in 67", "🤷")
        case .aura: return ("+1000 aura", "Pop Quiz: get the PhD bonus right", "😎")
        case .isThisReal: return ("Chat, is this real?", "Pop Quiz: ace the PhD bonus but flunk Kindergarten", "😳")
        case .brainrot: return ("Brainrot", "Pop Quiz: get an F in Kindergarten", "🫠")
        case .letHimCook: return ("Let him cook", "Pop Quiz: extra credit pays off (all 3 right, 2×)", "🍲")
        case .detention: return ("It's giving detention", "Pop Quiz: lose your extra credit on a miss", "😬")
        case .npc: return ("NPC", "Pop Quiz: the same wrong answer as a friend", "🤖")
        case .mid: return ("Mid", "Pop Quiz: no A's and no F's, all B's and C's", "😐")
        case .sigma: return ("Sigma", "Pop Quiz: win without your hall pass", "🗿")
        case .asIf: return ("As if", "Globle: take 20 or more guesses", "🙄")
        case .talkToTheHand: return ("Talk to the hand", "Globle: lose by just 1 guess", "✋")
        case .totallyRad: return ("Totally rad", "Globle: find it in 3 guesses or fewer", "🛹")
        case .whatever: return ("Whatever", "Globle: come last", "🤙")
        case .daBomb: return ("Da bomb", "Globle: win 3 times", "💣")
        case .latchkey: return ("Latchkey kid", "Globle: be first in the chat to play", "🔑")
        case .groovy: return ("Groovy", "Framed: guess the movie on the first frame", "🕺")
        case .farOut: return ("Far out", "Framed: get it on the last frame", "🌈")
        case .backInMyDay: return ("Back in my day", "Framed: miss the movie", "👴")
        case .okBoomer: return ("OK boomer", "Framed: miss it when a friend got it in 1 or 2", "👌")
        case .digIt: return ("Can you dig it", "Framed: play 5 days in a row", "🎞")
        case .riseAndShine: return ("Rise and shine", "Framed: play before 8 in the morning", "☕")
        case .pwned: return ("Pwned", "Contexto: beat everyone by 50 or more guesses", "🏆")
        case .epicFail: return ("Epic fail", "Contexto: give up on the word", "💀")
        case .ftw: return ("FTW", "Contexto: find the word in under 10 guesses", "🙌")
        case .lolwut: return ("lolwut", "Contexto: take 300 or more guesses", "❓")
        case .brb: return ("brb", "Contexto: be the last in the chat to play", "💤")
        case .leet: return ("1337", "Contexto: find the word in exactly 13 guesses", "👾")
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

    /// Days counted towards unlocking games. App Review types a code (it's in the review notes) to open them all,
    /// since a reviewer can't play for a month.
    var unlockDays: Int { defaults.bool(forKey: Self.reviewKey) ? .max : daysPlayed }
    private static let reviewKey = "review.openAllGames"
    private static let reviewCode = "DOODLEREVIEW26"

    func tryReviewCode(_ text: String) -> Bool {
        guard text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == Self.reviewCode else { return false }
        defaults.set(true, forKey: Self.reviewKey)
        return true
    }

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
                let others = state.players.filter { $0.id != me }
                if state.game == .framed, hour < 8 { win(.riseAndShine) }
                if state.game == .globle, others.isEmpty { win(.latchkey) }
                if state.game == .contexto, finished, !others.isEmpty { win(.brb) }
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

    /// Pop Quiz handed in: extra credit isn't in the bubble, so the quiz tells us.
    func handedIn(doubled: Bool, detention: Bool) -> [Stamp] {
        update { _, win in
            if doubled { win(.letHimCook) }
            if detention { win(.detention) }
        }
    }

    private func look(at state: GameState, me: String, finished: Bool, play: inout Play, win: (Stamp) -> Void) {
        guard let mine = state.players.first(where: { $0.id == me }) else { return }
        // A 0 is a flop, except where fewer wins (no hints in Strands).
        if (mine.score == 0 && state.higherIsBetter) || state.isMiss(mine.score) { win(.cantEven) }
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
        case .globle:
            if mine.score == 1 { win(.noCap) }
            if mine.score <= 3 { win(.totallyRad) }
            if mine.score >= 20 { win(.asIf) }
        case .framed:
            if mine.score == 1 { win(.noCap); win(.groovy) }
            if mine.score == 6 { win(.farOut) }
            if state.game.isMiss(mine.score) {
                win(.backInMyDay)
                if state.players.contains(where: { $0.id != me && $0.score <= 2 }) { win(.okBoomer) }
            }
        case .contexto:
            if state.game.isMiss(mine.score) { win(.epicFail) } else {
                if mine.score == 1 { win(.noCap) }
                if mine.score < 10 { win(.ftw) }
                if mine.score == 13 { win(.leet) }
                if mine.score >= 300 { win(.lolwut) }
            }
        case .popquiz:
            let marks = mine.marks ?? ""
            // Straight A's and the PhD bonus.
            if marks == "AAAAA★" { win(.noCap) }
            if marks.hasSuffix("★") { win(.aura) }
            if marks.hasPrefix("F") { win(.brainrot); if marks.hasSuffix("★") { win(.isThisReal) } }
            if marks.count >= 5, marks.prefix(5).allSatisfy({ "BC".contains($0) }) { win(.mid) }
            if mine.score % 100 == 67 { win(.sixSeven) }
            // By id, not name: two players can share a display name.
            let byID = state.players.map { (p: GameState.Player) -> GameState.Player in var q = p; q.name = q.id; return q }
            if QuizScore.greatMinds(byID).contains(where: { $0.2.contains(me) }) { win(.npc) }
        case .dles:
            // First try, or every one right.
            if let d = state.dle, d.lowerIsBetter ? mine.score == 1 : mine.score == d.m { win(.noCap) }
        }
        guard finished, state.players.count > 1 else { return }
        let others = state.players.filter { $0.id != me }
        let won = state.winners.contains { $0.id == me }
        play.won = won
        play.last = !won && state.ranked.last?.score == mine.score && state.ranked.first?.score != mine.score
        if play.last == true { win(.cooked); if state.game == .globle { win(.whatever) } }
        if !won, state.game == .globle, let best = state.ranked.first?.score, mine.score - best == 1 { win(.talkToTheHand) }
        if won, state.game == .popquiz, !(mine.guesses ?? "").contains("pass~") { win(.sigma) }
        if won, state.game == .contexto, others.allSatisfy({ $0.score - mine.score >= 50 }) { win(.pwned) }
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
        // Each dle is its own game (Wordle and Worldle are two); the same one twice still counts once.
        func kind(_ p: Play) -> String {
            guard p.game == .dles, let space = p.day.lastIndex(of: " ") else { return p.game.rawValue }
            return "dles " + String(p.day[..<space])
        }
        if days.contains(where: { d in Set(plays.filter { $0.date == d }.map(kind)).count >= 3 }) { won.append(.pumpkin) }
        if plays.filter({ $0.game == .globle && $0.won == true }).count >= 3 { won.append(.daBomb) }
        let framedDays = Set(plays.filter { $0.game == .framed }.compactMap(\.date))
        if framedDays.contains(where: { streak(endingAt: $0, framedDays) >= 5 }) { won.append(.digIt) }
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
        if let i = saved.plays.firstIndex(where: { $0.chat == chat && $0.game == state.game && $0.day == state.boardDay }) { return i }
        saved.plays.append(Play(chat: chat, game: state.game, day: state.boardDay))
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
