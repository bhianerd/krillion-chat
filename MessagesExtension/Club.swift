import Foundation

/// The group chat's weekly leaderboard. There is no server: every bubble carries this week's
/// finished games, and each device merges what it sees into its own copy for that chat.
/// Weeks start Monday (local time); a new week starts the board from zero.
struct Club: Codable, Equatable {
    /// The Monday that starts this week, "2026-12-07".
    var w: String
    /// One line per finished game: "maptap|December 8|Sam|Sam,Abs" (game, day, winners, players).
    var r: [String] = []
    /// All-time totals up to the start of this week: name -> [wins, games, weekly crowns].
    /// Missing in bubbles from older versions.
    var a: [String: [Int]]?
    /// This week's Pop Quiz report cards, one line per day: "2026-12-14|Sam:ABCFA★,Abs:AAABA·".
    /// Missing in bubbles from older versions (they ignore it).
    var q: [String]?

    struct Result: Equatable {
        var game: Game
        var day: String
        var winners: [String]
        var players: [String]
        /// Cleaned like the saved line, so a day with a comma or "|" still matches its own copy.
        var key: String { "\(game.rawValue)|\(Self.clean(day))" }

        static func clean(_ s: String) -> String { s.replacingOccurrences(of: "|", with: "/").replacingOccurrences(of: ",", with: " ") }

        var line: String {
            let clean = Self.clean
            return [game.rawValue, clean(day), winners.map(clean).joined(separator: ","), players.map(clean).joined(separator: ",")].joined(separator: "|")
        }

        init(game: Game, day: String, winners: [String], players: [String]) {
            self.game = game; self.day = day; self.winners = winners; self.players = players
        }

        init?(line: String) {
            let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 4, let g = Game(rawValue: parts[0]) else { return nil }
            game = g; day = parts[1]
            winners = parts[2].split(separator: ",").map(String.init)
            players = parts[3].split(separator: ",").map(String.init)
        }

        /// Whoever missed the day counts as having played it, with a 0: no win, one more game played.
        init(state: GameState, missed: [String] = []) {
            let names = state.players.map(\.name)
            self.init(game: state.game, day: state.boardDay, winners: state.winners.map(\.name),
                      players: names + missed.filter { !names.contains($0) })
        }
    }

    var results: [Result] { r.compactMap(Result.init(line:)) }

    /// Everyone the club has seen play, this week first (in the order they turned up), then earlier weeks.
    var roster: [String] {
        var names: [String] = []
        for res in results { for n in res.players where !names.contains(n) { names.append(n) } }
        for n in (a ?? [:]).keys.sorted() where !names.contains(n) { names.append(n) }
        return names
    }

    /// Who missed a game whose day is over, by name. Only when the club knows exactly who's left:
    /// a name from an old game could be someone who has since left the chat, so if there are more
    /// candidates than missing players, nobody is named.
    func missing(_ state: GameState, expected: Int, now: Date = Date()) -> [String] {
        let count = state.missedCount(expected: expected, now: now)
        guard count > 0 else { return [] }
        let played = Set(state.players.map(\.name))
        let others = roster.filter { !played.contains($0) && $0 != "Player" }
        return others.count <= count ? others : []
    }

    /// The finished game as one line for the board, with anyone who missed it.
    func result(for state: GameState, expected: Int, now: Date = Date()) -> Result {
        Result(state: state, missed: missing(state, expected: expected, now: now))
    }

    /// Adds a finished game. The same game and day only counts once, so merging is safe to repeat;
    /// a later copy (someone joined late) replaces the earlier one.
    mutating func add(_ result: Result) {
        if let i = r.firstIndex(where: { Result(line: $0)?.key == result.key }) {
            r[i] = result.line
        } else {
            r.append(result.line)
        }
        if r.count > 40 { r.removeFirst(r.count - 40) }   // keeps the bubble link small
    }

    mutating func merge(_ other: Club) {
        guard other.w == w else { return }
        if let theirs = other.a { a = Self.larger(a ?? [:], theirs) }
        for res in other.results where !r.contains(where: { Result(line: $0)?.key == res.key }) { add(res) }
        for (day, grades) in other.quizGrades { addGrades(day: day, grades) }
    }

    // MARK: Pop Quiz GPA

    /// Day → name → that day's report card marks.
    var quizGrades: [String: [String: String]] {
        var out: [String: [String: String]] = [:]
        for line in q ?? [] {
            let parts = line.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            for pair in parts[1].split(separator: ",") {
                let bits = pair.split(separator: ":", maxSplits: 1).map(String.init)
                if bits.count == 2 { out[parts[0], default: [:]][bits[0]] = bits[1] }
            }
        }
        return out
    }

    /// Adds (or updates) report cards for a day. Safe to repeat.
    mutating func addGrades(day: String, _ grades: [String: String]) {
        var all = quizGrades
        for (name, marks) in grades where QuizGrade.percent(marks) != nil { all[Result.clean(day), default: [:]][Result.clean(name).replacingOccurrences(of: ":", with: " ")] = marks }
        q = all.keys.sorted().suffix(7).map { day in
            day + "|" + all[day]!.keys.sorted().map { "\($0):\(all[day]![$0]!)" }.joined(separator: ",")
        }
    }

    struct GPAStanding: Equatable {
        var name: String
        var gpa: Double
        var present: Int
        var absent: Int
    }

    /// This week's Pop Quiz GPAs, best first (more days played breaks a tie). A day someone missed,
    /// after they first played this week and once it's over, counts as an F.
    func gpaStandings(today: String) -> [GPAStanding] {
        let grades = quizGrades
        // The whole week, so a day nobody in this chat played still counts against whoever had
        // started the week: your GPA is the same in every chat.
        let days = QuizGrade.days(around: today, length: 7)
        var names: [String] = []
        for d in days { for n in (grades[d] ?? [:]).keys.sorted() where !names.contains(n) { names.append(n) } }
        return names.compactMap { name -> GPAStanding? in
            let term = QuizGrade.Term(days: days, grades: grades.compactMapValues { $0[name] }, today: today)
            guard let gpa = term.gpa else { return nil }
            return GPAStanding(name: name, gpa: gpa, present: term.present, absent: term.absent)
        }.sorted { $0.gpa != $1.gpa ? $0.gpa > $1.gpa : $0.present > $1.present }
    }

    // MARK: All time

    struct AllTime: Equatable {
        var name: String
        var wins: Int
        var played: Int
        var crowns: Int
    }

    /// Earlier weeks' totals plus this week's games. This week's crown isn't won until Monday.
    var allTime: [AllTime] {
        Self.adding(standings, crowns: [], to: a ?? [:]).map { AllTime(name: $0.key, wins: $0.value[0], played: $0.value[1], crowns: $0.value[2]) }
            .sorted {
                if $0.wins != $1.wins { return $0.wins > $1.wins }
                if $0.crowns != $1.crowns { return $0.crowns > $1.crowns }
                if $0.played != $1.played { return $0.played < $1.played }
                return $0.name < $1.name
            }
    }

    /// The totals a new week starts from, once this one is over.
    var closingTotals: [String: [Int]] { Self.adding(standings, crowns: leaders.map(\.name), to: a ?? [:]) }

    private static func adding(_ rows: [Standing], crowns: [String], to base: [String: [Int]]) -> [String: [Int]] {
        var all = base.mapValues(tidy)
        for row in rows {
            let old = all[row.name] ?? [0, 0, 0]
            all[row.name] = [old[0] + row.wins, old[1] + row.played, old[2] + (crowns.contains(row.name) ? 1 : 0)]
        }
        return all
    }

    /// Two copies of the same totals: the higher count knows about more games.
    static func larger(_ x: [String: [Int]], _ y: [String: [Int]]) -> [String: [Int]] {
        x.mapValues(tidy).merging(y.mapValues(tidy)) { p, q in zip(p, q).map { max($0, $1) } }
    }

    private static func tidy(_ n: [Int]) -> [Int] { (0..<3).map { $0 < n.count ? max(0, n[$0]) : 0 } }

    // MARK: Standings

    struct Standing: Equatable {
        var name: String
        var wins: Int
        var played: Int
        var winsByGame: [Game: Int]
    }

    var standings: [Standing] {
        var table: [String: Standing] = [:]
        var order: [String] = []
        for res in results {
            for p in res.players {
                if table[p] == nil { table[p] = Standing(name: p, wins: 0, played: 0, winsByGame: [:]); order.append(p) }
                table[p]!.played += 1
            }
            for w in res.winners {
                if table[w] == nil { table[w] = Standing(name: w, wins: 0, played: 0, winsByGame: [:]); order.append(w) }
                table[w]!.wins += 1
                table[w]!.winsByGame[res.game, default: 0] += 1
            }
        }
        return order.compactMap { table[$0] }.enumerated().sorted { a, b in
            if a.element.wins != b.element.wins { return a.element.wins > b.element.wins }
            if a.element.played != b.element.played { return a.element.played < b.element.played }
            return a.offset < b.offset
        }.map(\.element)
    }

    /// Everyone tied for the most wins (empty until someone has a win).
    var leaders: [Standing] {
        let s = standings
        guard let top = s.first?.wins, top > 0 else { return [] }
        return s.filter { $0.wins == top }
    }

    /// "Sam leads the club 5–3", "Abs and Sam are tied 3–3", or nil before anyone has won.
    var headline: String? {
        let s = standings
        guard let first = s.first, first.wins > 0 else { return nil }
        let second = s.count > 1 ? s[1].wins : 0
        let leaders = self.leaders
        if leaders.count > 1 {
            let names = leaders.map(\.name)
            return "\(names.dropLast().joined(separator: ", ")) and \(names.last!) are tied \(first.wins)–\(first.wins)"
        }
        return "\(first.name) leads the club \(first.wins)–\(second)"
    }

    // MARK: Weeks

    static func weekID(for date: Date = Date(), calendar: Calendar = .current) -> String {
        var cal = calendar
        cal.firstWeekday = 2   // Monday
        let start = cal.dateInterval(of: .weekOfYear, for: date)?.start ?? date
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = cal.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: start)
    }

    /// Whole days until next Monday 00:00 (1 on Sunday).
    static func daysUntilReset(from date: Date = Date(), calendar: Calendar = .current) -> Int {
        var cal = calendar
        cal.firstWeekday = 2
        guard let end = cal.dateInterval(of: .weekOfYear, for: date)?.end else { return 7 }
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: end).day ?? 7
        return max(1, days)
    }
}

/// This device's copy of each chat's leaderboard, plus last week's champion.
struct ClubStore {
    struct Saved: Codable {
        var club: Club
        var lastChampion: String?
    }

    let chatKey: String
    var defaults: UserDefaults = .standard
    var now: () -> Date = Date.init

    private var storageKey: String { "club.\(chatKey)" }

    // Keep the local name with the week we played, before a new week can replace it.
    func rememberPlayer(_ name: String) {
        guard name != "Player", !name.isEmpty else { return }
        let week = Club.weekID(for:now())
        defaults.set(name, forKey:storageKey + ".seat." + week)
    }

    private func award(_ club: Club) {
        let nameKey = storageKey + ".seat." + club.w
        let name = defaults.string(forKey:nameKey) ?? defaults.string(forKey:"kc.name")
        guard let name, name != "Player", !name.isEmpty,
              club.leaders.contains(where: { $0.name == name }),
              club.results.contains(where: { $0.players.contains(where: { $0 != name && $0 != "Player" }) })
        else { return }
        WeeklyPrizes(chat:chatKey,defaults:defaults).grant([club.w])
    }

    /// The current week's board. Rolls over (keeping last week's champion) when the week changed.
    func load() -> Saved {
        let week = Club.weekID(for: now())
        var saved = defaults.data(forKey: storageKey).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
            ?? Saved(club: Club(w: week))
        if saved.club.w < week {
            award(saved.club)
            saved = Saved(club: Club(w: week, a: saved.club.closingTotals), lastChampion: Self.champion(of: saved.club) ?? saved.lastChampion)
            save(saved)
        }
        return saved
    }

    func save(_ saved: Saved) {
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: storageKey) }
    }

    /// Folds in a board from a bubble. A newer week wins over ours; an older one is ignored.
    @discardableResult
    func merge(_ incoming: Club) -> Saved {
        var saved = load()
        if incoming.w > saved.club.w {
            award(saved.club)
            var next = incoming
            next.a = Club.larger(incoming.a ?? [:], saved.club.closingTotals)
            saved = Saved(club: next, lastChampion: Self.champion(of: saved.club) ?? saved.lastChampion)
        } else {
            saved.club.merge(incoming)
        }
        save(saved)
        return saved
    }

    @discardableResult
    func addGrades(day: String, _ grades: [String: String]) -> Saved {
        var saved = load()
        saved.club.addGrades(day: day, grades)
        save(saved)
        return saved
    }

    @discardableResult
    func add(_ result: Club.Result) -> Saved {
        var saved = load()
        saved.club.add(result)
        save(saved)
        return saved
    }

    static func champion(of club: Club) -> String? {
        let names = club.leaders.map(\.name)
        return names.isEmpty ? nil : names.joined(separator: " & ")
    }

    /// The same key for a chat every time this device opens it. It's made from the friends' ids alone:
    /// this person's own id changes on every restart in the simulator, and everything saved for the chat
    /// would seem to be gone. Switching the app off and on may change the friends' ids too: not covered.
    static func key(local: UUID, remote: [UUID]) -> String {
        guard !remote.isEmpty else { return oldKey(local: local, remote: remote) }
        return "friends,\(remote.map(\.uuidString).sorted().joined(separator: ","))".hashValueStable
    }

    /// Up to 1.21.1 the key included this person's own id.
    static func oldKey(local: UUID, remote: [UUID]) -> String {
        ([local] + remote).map(\.uuidString).sorted().joined(separator: ",").hashValueStable
    }

    /// Once per chat, copies what was saved under the old key: leaderboard, games, packs and cards.
    /// The old copy stays, and nothing already saved under the new key is replaced.
    static func adoptOldKey(local: UUID, remote: [UUID], defaults: UserDefaults = .standard) {
        let old = oldKey(local: local, remote: remote), new = key(local: local, remote: remote)
        let marker = "chat.moved.\(new)"
        guard old != new, !defaults.bool(forKey: marker) else { return }
        for (name, value) in defaults.dictionaryRepresentation() where name.contains(old) {
            let moved = name.replacingOccurrences(of: old, with: new)
            if defaults.object(forKey: moved) == nil { defaults.set(value, forKey: moved) }
        }
        // The stamp book notes the chat with each game, so today's game isn't counted again.
        if let book = defaults.data(forKey: StampBook.key), let text = String(data: book, encoding: .utf8), text.contains(old) {
            defaults.set(Data(text.replacingOccurrences(of: old, with: new).utf8), forKey: StampBook.key)
        }
        defaults.set(true, forKey: marker)
    }
}

private extension String {
    /// FNV-1a: a short key that stays the same between launches (Swift's hashValue doesn't).
    var hashValueStable: String {
        var h: UInt64 = 0xcbf29ce484222325
        for b in utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return String(h, radix: 36)
    }
}

extension GameState {
    /// One name for each player who missed the day ("Someone" when the club can't tell who),
    /// shown after everyone who played.
    func missedNames(expected: Int, club: Club?, now: Date = Date()) -> [String] {
        let n = missedCount(expected: expected, now: now)
        let named = club?.missing(self, expected: expected, now: now) ?? []
        return Array((named + Array(repeating: "Someone", count: max(0, n - named.count))).prefix(n))
    }
}
