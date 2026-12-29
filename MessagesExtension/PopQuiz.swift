import Foundation

// Pop Quiz: our own daily game. One subject a day for the whole chat, five levels from
// Kindergarten to College, three problems each, then a PhD bonus problem.
// Everything is made on the phone from the day's date, so everyone in the chat gets the same quiz
// with no server. Foundation only, so the tests can run it.
// Hand-written questions live in PopQuizBank.swift and are dealt by QuizDeck, so none repeats
// until its whole list has been used.

enum QuizSubject: String, CaseIterable {
    case math, words, science, geography, logic, grammar, elective

    /// Monday is math, Tuesday is words and grammar, and the weekend days each get an extra
    /// subject (see `Elective`).
    static func of(day: String) -> QuizSubject {
        guard let date = PopQuiz.dayFormatter.date(from: day) else { return .elective }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        switch cal.component(.weekday, from: date) {
        case 2: return .math
        case 3: return .words
        case 4: return .science
        case 5: return .geography
        case 6: return .logic
        default: return .elective
        }
    }

    var name: String {
        switch self {
        case .math: return "Math"
        case .words: return "Words & Grammar"
        case .science: return "Science"
        case .geography: return "Geography"
        case .logic: return "Logic"
        case .grammar: return "Grammar"
        case .elective: return "Extra Subject"
        }
    }

    /// "Math Monday". Weekend days are named by `PopQuiz.dayName` after their extra subject.
    var dayName: String {
        switch self {
        case .math: return "Math Monday"
        case .words: return "Words & Grammar Tuesday"
        case .science: return "Science Wednesday"
        case .geography: return "Geography Thursday"
        case .logic: return "Logic Friday"
        case .grammar: return "Grammar"
        case .elective: return "Extra Subject"
        }
    }

    var emoji: String {
        switch self {
        case .math: return "➗"
        case .words: return "🔤"
        case .science: return "🧪"
        case .geography: return "🌍"
        case .logic: return "🧩"
        case .grammar: return "✏️"
        case .elective: return "🎒"
        }
    }
}

/// The weekend subjects. Saturday and Sunday each get one, taking turns, so all ten come back
/// every five weeks.
enum Elective: String, CaseIterable {
    case history, health, art, computers, music, money, literature, languages, astronomy, civics

    var name: String {
        switch self {
        case .history: return "History"
        case .health: return "Health Science"
        case .art: return "Art"
        case .computers: return "Computer Science"
        case .music: return "Music"
        case .money: return "Money"
        case .literature: return "Literature"
        case .languages: return "World Languages"
        case .astronomy: return "Astronomy"
        case .civics: return "Civics"
        }
    }

    var emoji: String {
        switch self {
        case .history: return "🏛️"
        case .health: return "🩺"
        case .art: return "🎨"
        case .computers: return "💻"
        case .music: return "🎵"
        case .money: return "💰"
        case .literature: return "📚"
        case .languages: return "🗣️"
        case .astronomy: return "🔭"
        case .civics: return "⚖️"
        }
    }

    /// Saturday 2026-12-19 is History and Sunday the 20th is Health Science; then two new ones each weekend.
    static func of(day: String) -> Elective? {
        guard QuizSubject.of(day: day) == .elective, let n = PopQuiz.dayNumber(day) else { return nil }
        let week = Int((Double(n) / 7).rounded(.down)), sunday = n - week * 7 == 6 ? 1 : 0
        let i = ((week - 2) * 2 + sunday) % allCases.count
        return allCases[(i + allCases.count) % allCases.count]
    }
}

enum QuizLevel: Int, CaseIterable, Codable {
    case kindergarten, elementary, middle, high, college, phd

    static let classes: [QuizLevel] = [.kindergarten, .elementary, .middle, .high, .college]

    var name: String {
        switch self {
        case .kindergarten: return "Kindergarten"
        case .elementary: return "Elementary"
        case .middle: return "Middle School"
        case .high: return "High School"
        case .college: return "College"
        case .phd: return "PhD Bonus"
        }
    }

    var emoji: String {
        switch self {
        case .kindergarten: return "🖍️"
        case .elementary: return "🎒"
        case .middle: return "🔬"
        case .high: return "🏈"
        case .college: return "🎓"
        case .phd: return "🧠"
        }
    }

    /// Points for a right answer before the speed bonus.
    var points: Int { self == .phd ? 1500 : (rawValue + 1) * 100 }
}

struct QuizProblem: Equatable {
    enum Kind: Equatable {
        /// Tap one. Also used for odd-one-out, fix-the-sentence and higher-or-lower.
        case pick([String], answer: Int)
        /// Pop every bubble that fits.
        case pop([String], correct: Set<Int>)
        /// Tap the tiles in the right order (shown shuffled).
        case order([String])
        /// Type a whole number.
        case number(Int)
    }

    var format: String      // "Bubble Pop", "Odd One Out"…
    var prompt: String
    var kind: Kind
    /// Extra line under the prompt, e.g. the sentence to fix.
    var detail: String? = nil

    var answerText: String {
        switch kind {
        case .pick(let o, let a): return o[a]
        case .pop(let items, let c): return c.sorted().map { items[$0] }.joined(separator: ", ")
        case .order(let items): return items.joined(separator: " → ")
        case .number(let n): return String(n)
        }
    }
}

/// A small, fast random generator with a fixed seed, so every phone makes the same quiz.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64
    /// Where each hand-written list is up to. Only the quiz maker uses it.
    var deck = QuizDeck()

    init(seed: String) {
        // FNV-1a: stable across devices and launches, unlike `hashValue`.
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in seed.utf8 { h = (h ^ UInt64(b)) &* 0x100_0000_01b3 }
        state = h
    }

    mutating func next() -> UInt64 {
        state &+= 0x9e37_79b9_7f4a_7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
        z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
        return z ^ (z >> 31)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &self) }
    mutating func pick<T>(_ items: [T]) -> T { items[int(0...(items.count - 1))] }
    mutating func shuffled<T>(_ items: [T]) -> [T] { items.shuffled(using: &self) }
    mutating func sample<T>(_ items: [T], _ n: Int) -> [T] { Array(shuffled(items).prefix(n)) }
    mutating func coin() -> Bool { int(0...1) == 1 }
    /// The next question from a hand-written list (see `QuizDeck`). Doesn't use up any randomness.
    mutating func deal<T>(_ items: [T], _ key: String) -> T { deck.deal(items, key) }
}

/// Hands out hand-written questions in a shuffled order that only comes round again once the whole
/// list has been used. How far each list has got comes from replaying every quiz since
/// `PopQuiz.epoch`, so every phone agrees without a server.
struct QuizDeck: Equatable {
    private(set) var used: [String: Int] = [:]
    /// Dealt for the problem being made; kept only if the problem makes it into the quiz.
    private var pending: [String: Int] = [:]

    mutating func deal<T>(_ items: [T], _ key: String) -> T {
        let n = used[key, default: 0] + pending[key, default: 0]
        pending[key, default: 0] += 1
        return items[Self.order(items.count, key, round: n / items.count)[n % items.count]]
    }

    /// The shuffled order for one round through a list. A new round never starts with the
    /// question the last round ended on.
    static func order(_ count: Int, _ key: String, round: Int) -> [Int] {
        var r = SeededRandom(seed: "deck|\(key)|\(count)|\(round)")
        var order = Array(0..<count).shuffled(using: &r)
        if round > 0, count > 1 {
            var last = SeededRandom(seed: "deck|\(key)|\(count)|\(round - 1)")
            if Array(0..<count).shuffled(using: &last).last == order[0] { order.swapAt(0, 1) }
        }
        return order
    }

    mutating func keep() {
        for (k, v) in pending { used[k, default: 0] += v }
        pending = [:]
    }

    mutating func drop() { pending = [:] }
}

struct PopQuiz {
    let day: String
    let subject: QuizSubject
    /// Saturday's or Sunday's extra subject.
    let elective: Elective?
    /// Where every hand-written list is up to after this quiz (the next day starts here).
    let deckAfter: QuizDeck
    /// Three problems per class, then the PhD bonus.
    let levels: [(level: QuizLevel, problems: [QuizProblem])]

    static let perLevel = 3

    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// "History Saturday", "Math Monday"
    var dayName: String {
        guard let e = elective else { return subject.dayName }
        return "\(e.name) \(PopQuiz.dayNumber(day).map { ($0 % 7 + 7) % 7 == 6 ? "Sunday" : "Saturday" } ?? "Weekend")"
    }

    var emoji: String { elective?.emoji ?? subject.emoji }

    /// The quiz for a day ("2026-12-14"). Same day, same quiz, on every phone.
    init(day: String) {
        self.init(day: day, deck: PopQuiz.deck(before: day))
    }

    /// The quiz for a day, with the hand-written lists where they were left the day before.
    init(day: String, deck: QuizDeck) {
        self.day = day
        subject = QuizSubject.of(day: day)
        elective = Elective.of(day: day)
        var rng = SeededRandom(seed: "popquiz|\(day)")
        rng.deck = deck
        var built: [(level: QuizLevel, problems: [QuizProblem])] = []
        for level in QuizLevel.allCases {
            let count = level == .phd ? 1 : Self.perLevel
            var problems: [QuizProblem] = []
            var tries = 0
            while problems.count < count && tries < 40 {
                tries += 1
                rng.deck.drop()
                let p: QuizProblem
                if let e = elective {
                    p = QuizMaker.elective(e, level, &rng)
                } else {
                    let s = subject == .words && rng.coin() ? .grammar : subject
                    p = QuizMaker.make(s, level, &rng)
                }
                // No repeats, and no two of the same format in a row when we can help it.
                if problems.contains(where: { $0.prompt == p.prompt && $0.detail == p.detail }) {
                    rng.deck.keep()     // used up, so the next try gets a different question
                    continue
                }
                if tries < 20, problems.last?.format == p.format, p.format != elective?.name { continue }
                rng.deck.keep()
                problems.append(p)
            }
            built.append((level: level, problems: problems))
        }
        rng.deck.drop()
        levels = built
        deckAfter = rng.deck
    }

    /// The first day the hand-written lists count from (a Monday).
    static let epoch = "2026-11-30"

    /// Days since `epoch` (negative before it).
    static func dayNumber(_ day: String) -> Int? {
        guard let d = dayFormatter.date(from: day), let e = dayFormatter.date(from: epoch) else { return nil }
        return Int((d.timeIntervalSince(e) / 86_400).rounded())
    }

    private static let deckLock = NSLock()
    /// Day number → where every list was at the start of that day.
    private static var deckCache: [Int: QuizDeck] = [:]

    /// Where every hand-written list is up to at the start of a day, by replaying each quiz since `epoch`.
    static func deck(before day: String) -> QuizDeck {
        guard let n = dayNumber(day), n > 0, n < 40_000, let e = dayFormatter.date(from: epoch) else { return QuizDeck() }
        deckLock.lock()
        defer { deckLock.unlock() }
        if let d = deckCache[n] { return d }
        var at = deckCache.keys.filter { $0 < n }.max() ?? 0
        var deck = deckCache[at] ?? QuizDeck()
        while at < n {
            let name = dayFormatter.string(from: e.addingTimeInterval(Double(at) * 86_400 + 43_200))
            deck = PopQuiz(day: name, deck: deck).deckAfter
            at += 1
            deckCache[at] = deck
        }
        return deck
    }

    var problems: [QuizProblem] { levels.flatMap(\.problems) }
}

// MARK: - Saved progress

/// Today's quiz so far, kept on the phone: closing Messages doesn't lose your place, and once you've
/// finished, opening Pop Quiz again shows your report card instead of a fresh quiz (like Krillion does).
struct QuizSave: Codable, Equatable {
    var day: String
    var answers: [[QuizAnswer]]
    var extraCredit: [Bool]
    var hallPassUsed: Bool
    var levelIndex: Int
    var done: Bool

    static func key(_ player: String) -> String { "kc.popquiz.save.\(player)" }

    /// The phone's own player. One save for every chat, so a quiz finished in one group chat
    /// shows its report card in the next one, the way Krillion keeps your result (the debug seats keep their own).
    static let owner = "me"

    /// Builds before 1.13.1 filed the save and history under each chat's own Messages id, so the
    /// quiz started over in every chat. Folds those into the owner's, once. `skip`: the debug seats' ids.
    static func adoptPerChatSaves(defaults: UserDefaults = .standard, skip: Set<String> = []) {
        let flag = "kc.popquiz.adopted"
        guard !defaults.bool(forKey: flag) else { return }
        defer { defaults.set(true, forKey: flag) }
        let savePrefix = key(""), historyPrefix = QuizHistory.key("")
        var best = defaults.data(forKey: key(owner)).flatMap { try? JSONDecoder().decode(QuizSave.self, from: $0) }
        var history: [String: String] = [:]
        for (k, value) in defaults.dictionaryRepresentation() {
            if k.hasPrefix(savePrefix) {
                let id = String(k.dropFirst(savePrefix.count))
                guard id != owner, !skip.contains(id), let data = value as? Data,
                      let s = try? JSONDecoder().decode(QuizSave.self, from: data) else { continue }
                if best.map({ s.isFurther(than: $0) }) ?? true { best = s }
            } else if k.hasPrefix(historyPrefix) {
                let id = String(k.dropFirst(historyPrefix.count))
                guard id != owner, !skip.contains(id), let h = value as? [String: String] else { continue }
                history.merge(h) { a, _ in a }
            }
        }
        best?.store(player: owner, defaults: defaults)
        for (day, marks) in history.sorted(by: { $0.key < $1.key }) where QuizHistory.load(player: owner, defaults: defaults)[day] == nil {
            QuizHistory.record(day: day, marks: marks, player: owner, defaults: defaults)
        }
    }

    /// A later day, or the same day further along.
    func isFurther(than other: QuizSave) -> Bool {
        if day != other.day { return day > other.day }
        if done != other.done { return done }
        return answers.joined().count > other.answers.joined().count
    }

    /// The save for that day, if there is one. Only the latest day is kept.
    static func load(day: String, player: String, defaults: UserDefaults = .standard) -> QuizSave? {
        guard let data = defaults.data(forKey: key(player)),
              let s = try? JSONDecoder().decode(QuizSave.self, from: data), s.day == day else { return nil }
        return s
    }

    func store(player: String, defaults: UserDefaults = .standard) {
        // Only the latest day is kept, so an older quiz never replaces a newer day's progress.
        if let saved = defaults.data(forKey: Self.key(player)).flatMap({ try? JSONDecoder().decode(QuizSave.self, from: $0) }),
           saved.day > day { return }
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key(player)) }
    }
}

// MARK: - Grades and GPA

/// Letter grades with + and −, on a 4.0 scale, from a day's report card marks ("ABCFA★").
/// Harder classes count for more, like a weighted GPA: Kindergarten 1×, Elementary 1.25×, Middle
/// School 1.5×, High School 1.75×, College 2×. Each class's grade is how many of its 3 it got right.
/// The PhD bonus adds 2 points to the day's percent, like an AP class.
enum QuizGrade {
    static let weights: [Double] = [1, 1.25, 1.5, 1.75, 2]

    /// The day's weighted percent, 0–100. Nil if the marks aren't a Pop Quiz report card.
    static func percent(_ marks: String) -> Double? {
        let letters = Array(marks)
        guard letters.count >= 5 else { return nil }
        var sum = 0.0
        for i in 0..<5 {
            guard let right = ["A": 3.0, "B": 2, "C": 1, "F": 0][String(letters[i])] else { return nil }
            sum += weights[i] * right / 3
        }
        let bonus = letters.count > 5 && letters[5] == "★" ? 2.0 : 0
        return min(100, sum / weights.reduce(0, +) * 100 + bonus)
    }

    /// School cut-offs: 97 A+, 93 A, 90 A−, 87 B+ … 60 D−, below that F.
    static let scale: [(cut: Double, letter: String, points: Double)] = [
        (97, "A+", 4.0), (93, "A", 4.0), (90, "A−", 3.7), (87, "B+", 3.3), (83, "B", 3.0), (80, "B−", 2.7),
        (77, "C+", 2.3), (73, "C", 2.0), (70, "C−", 1.7), (67, "D+", 1.3), (63, "D", 1.0), (60, "D−", 0.7), (0, "F", 0),
    ]

    static func letter(_ percent: Double) -> String { scale.first { percent >= $0.cut - 0.0001 }!.letter }
    static func points(_ percent: Double) -> Double { scale.first { percent >= $0.cut - 0.0001 }!.points }

    /// A GPA as a letter (3.85 → "A", 3.5 → "A−"): the nearest grade at or below it.
    static func letter(gpa: Double) -> String {
        let steps: [(Double, String)] = [(3.85, "A"), (3.5, "A−"), (3.15, "B+"), (2.85, "B"), (2.5, "B−"), (2.15, "C+"),
                                         (1.85, "C"), (1.5, "C−"), (1.15, "D+"), (0.85, "D"), (0.5, "D−")]
        return steps.first { gpa >= $0.0 }?.1 ?? "F"
    }

    static func format(_ gpa: Double) -> String { String(format: "%.2f", gpa) }

    /// Days in the same Pop Quiz week (Monday first) or 6-week grading period as `day`.
    static func days(around day: String, length: Int) -> [String] {
        guard let n = PopQuiz.dayNumber(day), let e = PopQuiz.dayFormatter.date(from: PopQuiz.epoch) else { return [day] }
        let start = Int((Double(n) / Double(length)).rounded(.down)) * length
        return (start..<(start + length)).map { PopQuiz.dayFormatter.string(from: e.addingTimeInterval(Double($0) * 86_400 + 43_200)) }
    }

    /// Which grading period a day is in, counting from 1.
    static func period(of day: String) -> Int { (PopQuiz.dayNumber(day).map { Int((Double($0) / 42).rounded(.down)) } ?? 0) + 1 }

    /// What the day's quiz was about: "Math", "Words & Grammar", "History"…
    static func subject(of day: String) -> String { Elective.of(day: day)?.name ?? QuizSubject.of(day: day).name }

    /// One person's grades over a week or grading period. Days are counted from the first one they
    /// played: a day missed after that (and already over) is absent, which counts as an F.
    struct Term: Equatable {
        var days: [String]
        /// Day → that day's marks.
        var grades: [String: String]
        var today: String

        var counted: [(day: String, points: Double)] {
            guard let first = days.first(where: { grades[$0].flatMap(QuizGrade.percent) != nil }) else { return [] }
            return days.filter { $0 >= first }.compactMap { d -> (day: String, points: Double)? in
                if let pct = grades[d].flatMap(QuizGrade.percent) { return (d, QuizGrade.points(pct)) }
                return d < today ? (d, 0) : nil
            }
        }

        var gpa: Double? {
            let c = counted
            return c.isEmpty ? nil : c.map(\.points).reduce(0, +) / Double(c.count)
        }

        var present: Int { days.filter { grades[$0].flatMap(QuizGrade.percent) != nil }.count }
        var absent: Int { counted.count - present }

        /// GPA by subject, best first.
        var bySubject: [(subject: String, gpa: Double)] {
            var sums: [String: (Double, Int)] = [:]
            var order: [String] = []
            for (d, pts) in counted {
                let s = QuizGrade.subject(of: d)
                if sums[s] == nil { order.append(s) }
                sums[s, default: (0, 0)].0 += pts
                sums[s, default: (0, 0)].1 += 1
            }
            return order.map { ($0, sums[$0]!.0 / Double(sums[$0]!.1)) }.enumerated()
                .sorted { $0.element.1 != $1.element.1 ? $0.element.1 > $1.element.1 : $0.offset < $1.offset }
                .map { (subject: $0.element.0, gpa: $0.element.1) }
        }
    }
}

/// Every Pop Quiz you've finished on this phone (day → marks), for the weekly and grading period report cards.
enum QuizHistory {
    static func key(_ player: String) -> String { "kc.popquiz.history.\(player)" }

    static func load(player: String, defaults: UserDefaults = .standard) -> [String: String] {
        defaults.dictionary(forKey: key(player)) as? [String: String] ?? [:]
    }

    /// Your report cards for the week (Monday first) that `day` is in.
    static func week(of day: String, player: String, defaults: UserDefaults = .standard) -> [String: String] {
        let days = Set(QuizGrade.days(around: day, length: 7))
        return load(player: player, defaults: defaults).filter { days.contains($0.key) && QuizGrade.percent($0.value) != nil }
    }

    /// Keeps the last 100 days.
    static func record(day: String, marks: String, player: String, defaults: UserDefaults = .standard) {
        var all = load(player: player, defaults: defaults)
        all[day] = marks
        if all.count > 100 { for d in all.keys.sorted().prefix(all.count - 100) { all[d] = nil } }
        defaults.set(all, forKey: key(player))
    }
}

// MARK: - Scoring

/// How one problem went.
struct QuizAnswer: Equatable, Codable {
    var given: String       // what they answered, for the reveal
    var right: Bool
    var seconds: Double
    var hallPass = false
}

enum QuizScore {
    /// Full speed bonus (+50%) inside 4 seconds, none after 24.
    static func points(level: QuizLevel, seconds: Double) -> Int {
        let bonus = max(0, min(1, (24 - seconds) / 20)) * 0.5
        return Int((Double(level.points) * (1 + bonus)).rounded())
    }

    /// A class's points. Extra credit doubles them if all three are right, and loses them all
    /// (detention) on any miss. A hall pass skips a problem without counting as a miss.
    static func levelPoints(_ level: QuizLevel, _ answers: [QuizAnswer], extraCredit: Bool) -> Int {
        let base = answers.filter(\.right).reduce(0) { $0 + points(level: level, seconds: $1.seconds) }
        guard extraCredit else { return base }
        let missed = answers.contains { !$0.right && !$0.hallPass }
        return missed ? 0 : base * 2
    }

    /// Report card letter for a class: 3 right is an A, 0 is an F.
    static func grade(_ answers: [QuizAnswer]) -> Character {
        switch answers.filter(\.right).count {
        case 3...: return "A"
        case 2: return "B"
        case 1: return "C"
        default: return "F"
        }
    }

    /// The bubble's marks: five letters, then ★ if the PhD bonus was right, · if not.
    static func marks(_ answers: [[QuizAnswer]]) -> String {
        var s = String(answers.prefix(5).map(grade))
        if answers.count > 5 { s.append(answers[5].first?.right == true ? "★" : "·") }
        return s
    }

    /// Every answer, short, for the reveal: "7~1|Pluto~0|…" (1 = right).
    static func guesses(_ answers: [[QuizAnswer]]) -> String? {
        let parts = answers.joined().map { a -> String in
            let text = a.hallPass ? "pass" : String(a.given.replacingOccurrences(of: "|", with: "/").replacingOccurrences(of: "~", with: "-").prefix(9))
            return "\(text)~\(a.right ? 1 : 0)"
        }
        let joined = parts.joined(separator: "|")
        return joined.isEmpty ? nil : String(joined.prefix(Guesses.maxLength))
    }

    /// Problems where two or more people gave the same wrong answer: (problem number from 1, answer, names).
    static func greatMinds(_ players: [GameState.Player]) -> [(Int, String, [String])] {
        let decoded = players.map { ($0.name, Guesses.decode($0.guesses)) }
        let count = decoded.map(\.1.count).max() ?? 0
        var out: [(Int, String, [String])] = []
        for i in 0..<count {
            var byAnswer: [String: [String]] = [:]
            for (name, g) in decoded where i < g.count && g[i].km == 0 && g[i].place != "pass" {
                byAnswer[g[i].place.lowercased(), default: []].append(name)
            }
            for (answer, names) in byAnswer.sorted(by: { $0.key < $1.key }) where names.count > 1 {
                let shown = decoded.compactMap { i < $0.1.count && $0.1[i].place.lowercased() == answer ? $0.1[i].place : nil }.first ?? answer
                out.append((i + 1, shown, names))
            }
        }
        return out
    }
}

// MARK: - Problem makers

enum QuizMaker {
    static func make(_ s: QuizSubject, _ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        switch s {
        case .math, .elective: return math(l, &r)
        case .logic: return logic(l, &r)
        case .words: return words(l, &r)
        case .grammar: return grammar(l, &r)
        case .science: return science(l, &r)
        case .geography: return geography(l, &r)
        }
    }

    /// Four choices with the right one somewhere random.
    static func pick(_ format: String, _ prompt: String, right: String, wrong: [String], detail: String? = nil, _ r: inout SeededRandom) -> QuizProblem {
        var seen = Set([right])
        var options = [right]
        for w in r.shuffled(wrong) where options.count < 4 && !seen.contains(w) { seen.insert(w); options.append(w) }
        options = r.shuffled(options)
        return QuizProblem(format: format, prompt: prompt, kind: .pick(options, answer: options.firstIndex(of: right)!), detail: detail)
    }

    /// Two choices: which is more (or less).
    static func higher(_ prompt: String, _ a: (String, Double), _ b: (String, Double), more: Bool, _ r: inout SeededRandom) -> QuizProblem {
        let options = r.shuffled([a, b])
        let best = more ? (options[0].1 >= options[1].1 ? 0 : 1) : (options[0].1 <= options[1].1 ? 0 : 1)
        return QuizProblem(format: "Higher or Lower", prompt: prompt, kind: .pick(options.map(\.0), answer: best))
    }

    static func pop(_ prompt: String, yes: [String], no: [String], _ r: inout SeededRandom) -> QuizProblem {
        let nYes = min(yes.count, r.int(2...3))
        let chosen = r.sample(yes, nYes).map { ($0, true) } + r.sample(no, 6 - nYes).map { ($0, false) }
        let mixed = r.shuffled(chosen)
        return QuizProblem(format: "Bubble Pop", prompt: prompt,
                           kind: .pop(mixed.map(\.0), correct: Set(mixed.indices.filter { mixed[$0].1 })))
    }

    static func order(_ prompt: String, _ items: [String]) -> QuizProblem {
        QuizProblem(format: "Line Up", prompt: prompt, kind: .order(items))
    }

    static func number(_ format: String, _ prompt: String, _ answer: Int, detail: String? = nil) -> QuizProblem {
        QuizProblem(format: format, prompt: prompt, kind: .number(answer), detail: detail)
    }

    // MARK: Math

    static func isPrime(_ n: Int) -> Bool {
        guard n > 1 else { return false }
        var d = 2
        while d * d <= n { if n % d == 0 { return false }; d += 1 }
        return true
    }

    static func choose(_ n: Int, _ k: Int) -> Int {
        var c = 1
        for i in 0..<k { c = c * (n - i) / (i + 1) }
        return c
    }

    static func math(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        switch l {
        case .kindergarten:
            switch r.int(0...2) {
            case 0:
                let a = r.int(1...9), b = r.int(1...9)
                return number("Quick Math", "\(a) + \(b) = ?", a + b)
            case 1:
                let n = r.int(3...7)
                return pop("Pop every number bigger than \(n)", yes: (n + 1...12).map(String.init), no: (0...n).map(String.init), &r)
            default:
                let nums = r.sample(Array(0...20), 4).sorted()
                return order("Line them up, smallest first", nums.map(String.init))
            }
        case .elementary:
            switch r.int(0...3) {
            case 0:
                let a = r.int(2...12), b = r.int(2...12)
                return number("Times Tables", "\(a) × \(b) = ?", a * b)
            case 1:
                let a = r.int(30...99), b = r.int(11...(a - 5))
                return number("Quick Math", "\(a) − \(b) = ?", a - b)
            case 2:
                let k = r.pick([3, 4, 5])
                let nums = Array(10...40)
                return pop("Pop every multiple of \(k)", yes: nums.filter { $0 % k == 0 }.map(String.init), no: nums.filter { $0 % k != 0 }.map(String.init), &r)
            default:
                let bags = r.int(3...9), each = r.int(3...9), ate = r.int(1...each)
                return number("Story Problem", "\(bags) bags with \(each) gumdrops each. You eat \(ate). How many are left?", bags * each - ate)
            }
        case .middle:
            switch r.int(0...3) {
            case 0:
                let pct = r.pick([10, 20, 25, 50, 75]), base = r.int(2...20) * 20
                return number("Percents", "\(pct)% of \(base) = ?", pct * base / 100)
            case 1:
                let x = r.int(2...12), a = r.int(2...9), b = r.int(1...20)
                return number("Solve for x", "\(a)x + \(b) = \(a * x + b)", x, detail: "What's x?")
            case 2:
                let fr = r.sample([(1, 2), (1, 3), (2, 3), (3, 4), (2, 5), (3, 5), (5, 8), (3, 8), (7, 10), (5, 6), (1, 4)], 4)
                let sorted = fr.sorted { Double($0.0) / Double($0.1) < Double($1.0) / Double($1.1) }
                return order("Smallest fraction first", sorted.map { "\($0.0)/\($0.1)" })
            default:
                let nums = r.sample(Array(-12...12), 4).sorted()
                return order("Line them up, smallest first", nums.map(String.init))
            }
        case .high:
            switch r.int(0...3) {
            case 0:
                let a = r.int(2...5), x = r.int(2...6), c = r.int(1...15)
                return number("Plug It In", "f(x) = \(a)x² − \(c). What's f(\(x))?", a * x * x - c)
            case 1:
                let nums = Array(20...70)
                return pop("Pop every prime", yes: nums.filter(isPrime).map(String.init), no: nums.filter { !isPrime($0) && $0 % 2 == 1 }.map(String.init), &r)
            case 2:
                let n = r.int(5...12)
                return number("Powers", "2^\(n) = ?", 1 << n)
            default:
                let a = r.int(2...9), b = r.int(2...9), c = r.int(2...6), d = r.int(1...9)
                return number("Order of Operations", "\(a) + \(b) × \(c) − \(d) = ?", a + b * c - d)
            }
        case .college:
            switch r.int(0...3) {
            case 0:
                let n = r.int(5...9), k = r.int(2...3)
                return number("Combinations", "How many ways to choose \(k) toppings from \(n)?", choose(n, k))
            case 1:
                let a = r.int(2...5), x = r.int(1...4)
                return number("Derivatives", "f(x) = \(a)x³. What's f′(\(x))?", 3 * a * x * x)
            case 2:
                let n = r.int(10...40)
                return number("Sum It Up", "1 + 2 + 3 + … + \(n) = ?", n * (n + 1) / 2)
            default:
                let b = r.int(3...9), e = r.int(2...3), m = r.pick([5, 7, 11])
                return number("Clock Math", "\(b)^\(e) mod \(m) = ?", Int(pow(Double(b), Double(e))) % m)
            }
        case .phd:
            switch r.int(0...2) {
            case 0:
                let n = r.int(25...60)
                return number("PhD Bonus", "How many zeros does \(n)! end with?", n / 5 + n / 25)
            case 1:
                let n = r.int(4...7)
                return number("PhD Bonus", "How many diagonals does a \(n + 4)-sided shape have?", (n + 4) * (n + 1) / 2)
            default:
                let n = r.int(6...9)
                return number("PhD Bonus", "How many ways can you climb \(n) stairs taking 1 or 2 at a time?", fib(n + 1))
            }
        }
    }

    static func fib(_ n: Int) -> Int {
        var a = 0, b = 1
        for _ in 0..<n { (a, b) = (b, a + b) }
        return a
    }

    // MARK: Logic

    static func logic(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        switch l {
        case .kindergarten:
            if r.coin() {
                let sets = [["🔴", "🔵"], ["🐶", "🐱"], ["⭐", "🌙", "☀️"], ["🍎", "🍌", "🍇"]]
                let s = r.pick(sets)
                let len = s.count == 2 ? 5 : 7
                let seq = (0..<len).map { s[$0 % s.count] }
                return pick("What Comes Next", seq.joined(separator: " ") + " ?", right: s[len % s.count], wrong: s + ["🟢", "🐸"], &r)
            }
            let groups: [([String], String)] = [(["🐶", "🐱", "🐰"], "🚗"), (["🍎", "🍌", "🍇"], "⚽"), (["🚗", "🚌", "🚲"], "🍰"), (["☀️", "🌙", "⭐"], "🐟"), (["🔺", "🟦", "🟡"], "🐝")]
            let g = r.pick(groups)
            return pick("Odd One Out", "Which one doesn't belong?", right: g.1, wrong: g.0, &r)
        case .elementary:
            let start = r.int(1...20), step = r.int(2...9)
            let seq = (0..<4).map { start + $0 * step }
            return number("What Comes Next", seq.map(String.init).joined(separator: ", ") + ", ?", start + 4 * step)
        case .middle:
            switch r.int(0...2) {
            case 0:
                let start = r.int(1...5), k = r.int(2...3)
                let seq = (0..<4).map { start * Int(pow(Double(k), Double($0))) }
                return number("What Comes Next", seq.map(String.init).joined(separator: ", ") + ", ?", start * Int(pow(Double(k), 4)))
            case 1:
                return lineUp(people: 3, &r)
            default:
                let a = r.int(1...9), up = r.int(2...6), down = r.int(1...(up - 1))
                var seq = [a]
                for i in 0..<5 { seq.append(seq.last! + (i % 2 == 0 ? up : -down)) }
                return number("What Comes Next", seq.prefix(5).map(String.init).joined(separator: ", ") + ", ?", seq[5])
            }
        case .high:
            switch r.int(0...2) {
            case 0:
                let o = r.int(1...6)
                let seq = (1...5).map { $0 * $0 + o }
                return number("What Comes Next", seq.prefix(4).map(String.init).joined(separator: ", ") + ", ?", seq[4])
            case 1:
                return lineUp(people: 4, &r)
            default:
                let a = r.int(1...4), b = r.int(1...5)
                var seq = [a, b]
                for _ in 0..<4 { seq.append(seq[seq.count - 1] + seq[seq.count - 2]) }
                return number("What Comes Next", seq.prefix(5).map(String.init).joined(separator: ", ") + ", ?", seq[5])
            }
        case .college:
            switch r.int(0...2) {
            case 0:
                let primes = (2...60).filter(isPrime)
                let i = r.int(2...8)
                return number("What Comes Next", primes[i..<(i + 4)].map(String.init).joined(separator: ", ") + ", ?", primes[i + 4])
            case 1:
                return lineUp(people: 5, &r)
            default:
                let k = r.int(2...4)
                let seq = (1...5).map { $0 * ($0 + 1) / 2 * k }
                return number("What Comes Next", seq.prefix(4).map(String.init).joined(separator: ", ") + ", ?", seq[4])
            }
        case .phd:
            let x = r.deal(riddles, "logic.phd")
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
    }

    static let names = ["Ava", "Ben", "Cy", "Dee", "Eli", "Fay", "Gus", "Ivy", "Jo", "Kit"]

    /// "Ava is taller than Ben. Cy is shorter than Ben…" → tallest first.
    static func lineUp(people n: Int, _ r: inout SeededRandom) -> QuizProblem {
        let order = r.sample(names, n)    // tallest first
        var clues: [String] = []
        for i in 0..<(n - 1) {
            clues.append(r.coin() ? "\(order[i]) is taller than \(order[i + 1])." : "\(order[i + 1]) is shorter than \(order[i]).")
        }
        return QuizProblem(format: "Line Up", prompt: "Tallest first", kind: .order(order), detail: r.shuffled(clues).joined(separator: " "))
    }

    // MARK: Words

    /// Believable misspellings: double or undouble a letter, swap a vowel, swap two letters.
    static func misspell(_ w: String, _ r: inout SeededRandom) -> [String] {
        let chars = Array(w)
        var out = Set<String>()
        for _ in 0..<20 where out.count < 3 {
            var c = chars
            let i = r.int(1...(c.count - 2))
            switch r.int(0...2) {
            case 0:
                if c[i] == c[i + 1] { c.remove(at: i) } else { c.insert(c[i], at: i) }
            case 1:
                let vowels: [Character] = ["a", "e", "i", "o", "u"]
                if vowels.contains(c[i]) { c[i] = r.pick(vowels.filter { $0 != c[i] }) } else { c.swapAt(i, i + 1) }
            default:
                c.swapAt(i, i + 1)
            }
            let s = String(c)
            if s != w { out.insert(s) }
        }
        return out.sorted()
    }

    static func words(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = l.rawValue
        switch (l, r.int(0...2)) {
        case (.phd, _):
            let w = r.deal(spellingWords[5], "words.spell.5")
            return pick("PhD Bonus", "Which is spelled right?", right: w, wrong: misspell(w, &r), &r)
        case (.kindergarten, 0):
            let x = r.deal(rhymes, "words.rhyme")
            return pick("Rhyme Time", "What rhymes with \(x.0)?", right: x.1, wrong: x.2, &r)
        case (_, 0) where level >= 2:
            let x = r.deal(opposites[min(level, 4)], "words.opposite.\(min(level, 4))")
            return pick("Opposites", "What's the opposite of \"\(x.0)\"?", right: x.1, wrong: x.2, &r)
        case (.college, 1):
            let x = r.deal(meanings, "words.meaning")
            return pick("Word Nerd", "What does \"\(x.0)\" mean?", right: x.1, wrong: x.2, &r)
        case (_, 1):
            let w = r.deal(spellingWords[level], "words.spell.\(level)")
            return pick("Spelling Bee", "Which is spelled right?", right: w, wrong: misspell(w, &r), &r)
        default:
            // Unscramble: tap the letters in order.
            let pool = spellingWords[level].filter { $0.count <= (l == .kindergarten ? 4 : 9) }
            let w = r.deal(pool.isEmpty ? ["frog"] : pool, "words.scramble.\(level)").lowercased()
            return QuizProblem(format: "Unscramble", prompt: "Spell the word", kind: .order(w.map { String($0) }), detail: hint(w))
        }
    }

    static func hint(_ w: String) -> String {
        return "Hint: \(hints[w] ?? "\(w.count) letters")"
    }

    // MARK: Grammar

    /// Where the wrong word is in a Fix It sentence ("could of" → "of"), ignoring punctuation and case.
    static func fixItIndex(_ words: [String], _ wrong: String) -> Int? {
        let bare = { (w: String) in w.lowercased().trimmingCharacters(in: .punctuationCharacters.subtracting(CharacterSet(charactersIn: "'’"))) }
        let hits = words.indices.filter { bare(words[$0]) == bare(wrong) }
        return hits.count == 1 ? hits[0] : nil
    }

    static let nouns = ["dog", "table", "city", "pizza", "teacher", "river", "phone", "cloud", "guitar", "idea"]
    static let verbs = ["run", "jump", "sing", "eat", "think", "swim", "write", "laugh", "build", "fly"]
    static let adjectives = ["fuzzy", "loud", "bright", "tiny", "sleepy", "brave", "shiny", "grumpy", "soft", "quick"]
    static let adverbs = ["quickly", "softly", "always", "very", "loudly", "never", "gently", "often", "rarely", "well"]

    static func grammar(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = min(l.rawValue, 4)
        if l == .phd {
            let x = r.deal(grammarPhD, "grammar.phd")
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
        switch r.int(0...2) {
        case 0:
            let (sentence, wrong) = r.deal(fixIts[level], "grammar.fixit.\(level)")
            let words = sentence.split(separator: " ").map(String.init)
            return QuizProblem(format: "Fix It", prompt: "Tap the word that's wrong", kind: .pick(words, answer: fixItIndex(words, wrong) ?? 0))
        case 1:
            let kinds: [(String, [String])] = [("nouns", nouns), ("verbs", verbs), ("adjectives", adjectives), ("adverbs", adverbs)]
            let k = r.pick(Array(kinds.prefix(min(4, level + 2))))
            let others = kinds.filter { $0.0 != k.0 }.flatMap(\.1)
            return pop("Pop the \(k.0)", yes: k.1, no: others, &r)
        default:
            let x = r.deal(plurals[level], "grammar.plural.\(level)")
            return pick("Plurals", "More than one \(x.0)?", right: x.1, wrong: x.2, &r)
        }
    }

    // MARK: Science

    static func science(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = min(l.rawValue, 4)
        if l == .phd {
            let x = r.deal(sciencePhD, "science.phd")
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
        switch (l, r.int(0...2)) {
        case (_, 0):
            let x = r.deal(facts[level], "science.fact.\(level)")
            return pick("Lab Check", x.0, right: x.1, wrong: x.2, &r)
        case (.kindergarten, _), (.elementary, 1):
            return pop("Pop the mammals", yes: mammals, no: notMammals, &r)
        case (.elementary, _):
            let start = r.int(0...4)
            return order("Closest to the Sun first", Array(planets[start..<(start + 4)]))
        case (.middle, 1):
            let e = r.deal(elementsEasy, "science.element.2")
            return pick("Element Symbols", "What's the symbol for \(e.0)?", right: e.1, wrong: (elementsEasy + elementsHard).map(\.1).filter { $0 != e.1 }, &r)
        case (.middle, _):
            let speed = r.int(3...12) * 5, hours = r.int(2...6)
            return number("Speed Math", "A train goes \(speed) km/h for \(hours) hours. How many km?", speed * hours)
        case (.high, 1):
            let e = r.deal(elementsHard, "science.element.3")
            return pick("Element Symbols", "What's the symbol for \(e.0)?", right: e.1, wrong: (elementsEasy + elementsHard).map(\.1).filter { $0 != e.1 }, &r)
        case (.high, _):
            let i = r.int(2...5), res = r.int(2...12)
            return number("Ohm's Law", "\(i) amps through \(res) ohms. How many volts?", i * res)
        case (.college, 1):
            let mass = r.int(2...10), acc = r.int(2...10)
            return number("Physics", "A \(mass) kg cart speeds up at \(acc) m/s². Force in newtons?", mass * acc)
        default:
            let ladder = ["Proton", "Atom", "Virus", "Bacterium", "Human cell", "Ant"]
            let start = r.int(0...2)
            return order("Smallest first", Array(ladder[start..<(start + 4)]))
        }
    }

    // MARK: Geography

    static func geography(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = min(l.rawValue, 4)
        if l == .phd {
            let x = r.deal(geographyPhD, "geography.phd")
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
        let pool = countries.filter { $0.5 <= level && $0.5 >= max(0, level - 2) }
        switch (l, r.int(0...2)) {
        case (.kindergarten, 0):
            return pop("Pop the oceans", yes: ["Pacific", "Atlantic", "Indian", "Arctic"], no: ["Sahara", "Amazon", "Everest", "Nile", "Alps", "Asia"], &r)
        case (.kindergarten, 1):
            let x = r.deal(mapSkills, "geography.map")
            return pick("Map Skills", x.0, right: x.1, wrong: x.2, &r)
        case (.kindergarten, _):
            return order("Smallest first", ["Puddle", "Pond", "Lake", "Ocean"])
        case (_, 0):
            let c = r.deal(pool, "geography.capital.\(level)")
            return pick("Capitals", "What's the capital of \(c.0)?", right: c.1, wrong: pool.filter { $0.0 != c.0 }.map(\.1) + countries.map(\.1), &r)
        case (.elementary, _):
            let c = r.deal(pool, "geography.continent")
            return pick("Continents", "Which continent is \(c.0) in?", right: c.2, wrong: ["Europe", "Asia", "Africa", "North America", "South America", "Oceania"], &r)
        case (_, 1):
            // Far enough apart to be a fair question.
            let a = r.pick(pool), b = r.pick(pool.filter { abs($0.3 - a.3) >= 2 })
            return higher("Which capital is farther north?", (a.1, a.3), (b.1, b.3), more: true, &r)
        default:
            if l == .college {
                let a = r.pick(pool), b = r.pick(pool.filter { max($0.4, a.4) >= min($0.4, a.4) * 1.25 })
                return higher("Which country has more people?", (a.0, a.4), (b.0, b.4), more: true, &r)
            }
            var four: [(String, String, String, Double, Double, Int)] = []
            for c in r.shuffled(pool) where four.count < 4 && !four.contains(where: { max($0.4, c.4) < min($0.4, c.4) * 1.2 }) { four.append(c) }
            four.sort { $0.4 > $1.4 }
            return order("Most people first", four.map(\.0))
        }
    }

    // MARK: Weekend subjects

    /// Kindergarten and Elementary get the easy list, Middle and High School the medium one, College
    /// and the PhD bonus the hard one. Some subjects also mix in made-up problems for variety.
    static func elective(_ e: Elective, _ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let tier = l == .phd ? 2 : l.rawValue / 2
        let format = l == .phd ? "PhD Bonus" : e.name
        if l != .phd, r.int(0...3) == 0, let p = electiveExtra(e, tier, &r) { return p }
        let bank = electives[e]![tier]
        let x = r.deal(bank, "elective.\(e.rawValue).\(tier)")
        return pick(format, x.0, right: x.1, wrong: x.2, &r)
    }

    /// Made-up problems for a weekend subject, or nil if it has none at that tier.
    static func electiveExtra(_ e: Elective, _ tier: Int, _ r: inout SeededRandom) -> QuizProblem? {
        switch (e, tier) {
        case (.history, 1...):
            // Four events, oldest first, far enough apart to be fair.
            var four: [(String, Int)] = []
            for x in r.shuffled(historyDates) where four.count < 4 && !four.contains(where: { abs($0.1 - x.1) < 15 }) { four.append(x) }
            return order("Oldest first", four.sorted { $0.1 < $1.1 }.map(\.0))
        case (.computers, 1):
            let n = r.int(5...31)
            return number("Binary", "What is \(String(n, radix: 2)) in binary as a normal number?", n)
        case (.computers, 2):
            let n = r.int(17...255)
            return number("Hexadecimal", "What is hex \(String(n, radix: 16).uppercased()) as a normal number?", n)
        case (.money, 0):
            let price = r.int(2...9), paid = r.pick([10, 20])
            return number("Making Change", "A toy costs $\(price). You pay with $\(paid). How much change?", paid - price)
        case (.money, 1):
            let pct = r.pick([10, 20, 25, 50]), price = r.int(2...12) * 20
            return number("On Sale", "A $\(price) jacket is \(pct)% off. What does it cost now, in dollars?", price - price * pct / 100)
        case (.money, 2):
            let start = r.int(1...9) * 100, rate = r.pick([10, 20])
            return number("Compound Interest", "$\(start) earns \(rate)% a year, compounded. Dollars after 2 years?", start * (100 + rate) * (100 + rate) / 10_000)
        case (.languages, _):
            let w = r.deal(vocab, "elective.languages.vocab")
            let lang = r.int(0...2)
            let names = ["Spanish", "French", "German"]
            return pick("Say It In \(names[lang])", "How do you say \"\(w.0)\" in \(names[lang])?", right: w.1[lang],
                        wrong: vocab.filter { $0.0 != w.0 }.map { $0.1[lang] }, &r)
        case (.astronomy, 0):
            let start = r.int(0...4)
            return order("Closest to the Sun first", Array(planets[start..<(start + 4)]))
        case (.astronomy, 1...):
            let two = r.sample(Array(planetFacts), 2)
            return higher("Which planet is bigger?", (two[0].0, two[0].1), (two[1].0, two[1].1), more: true, &r)
        default:
            return nil
        }
    }
}
