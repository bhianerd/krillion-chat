import Foundation

// Pop Quiz: our own daily game. One subject a day for the whole chat, five levels from
// Kindergarten to College, three problems each, then a PhD bonus problem.
// Everything is made on the phone from the day's date, so everyone in the chat gets the same quiz
// with no server. Foundation only, so the tests can run it.

enum QuizSubject: String, CaseIterable {
    case math, words, science, geography, logic, grammar, mixed

    /// Monday is math, Sunday mixes everything.
    static func of(day: String) -> QuizSubject {
        guard let date = PopQuiz.dayFormatter.date(from: day) else { return .mixed }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        switch cal.component(.weekday, from: date) {
        case 2: return .math
        case 3: return .words
        case 4: return .science
        case 5: return .geography
        case 6: return .logic
        case 7: return .grammar
        default: return .mixed
        }
    }

    var name: String {
        switch self {
        case .math: return "Math"
        case .words: return "Spelling & Words"
        case .science: return "Science"
        case .geography: return "Geography"
        case .logic: return "Logic"
        case .grammar: return "Grammar"
        case .mixed: return "Mixed Bag"
        }
    }

    /// "Math Monday"
    var dayName: String {
        switch self {
        case .math: return "Math Monday"
        case .words: return "Words Tuesday"
        case .science: return "Science Wednesday"
        case .geography: return "Geography Thursday"
        case .logic: return "Logic Friday"
        case .grammar: return "Grammar Saturday"
        case .mixed: return "Mixed Bag Sunday"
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
        case .mixed: return "🎒"
        }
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
}

struct PopQuiz {
    let day: String
    let subject: QuizSubject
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

    /// The quiz for a day ("2026-12-14"). Same day, same quiz, on every phone.
    init(day: String) {
        self.day = day
        subject = QuizSubject.of(day: day)
        var rng = SeededRandom(seed: "popquiz|\(day)")
        var built: [(level: QuizLevel, problems: [QuizProblem])] = []
        for level in QuizLevel.allCases {
            let count = level == .phd ? 1 : Self.perLevel
            var problems: [QuizProblem] = []
            var tries = 0
            while problems.count < count && tries < 40 {
                tries += 1
                let s = subject == .mixed ? rng.pick(QuizSubject.allCases.filter { $0 != .mixed }) : subject
                let p = QuizMaker.make(s, level, &rng)
                // No repeats, and no two of the same format in a row when we can help it.
                if problems.contains(where: { $0.prompt == p.prompt && $0.detail == p.detail }) { continue }
                if tries < 20, problems.last?.format == p.format { continue }
                problems.append(p)
            }
            built.append((level: level, problems: problems))
        }
        levels = built
    }

    var problems: [QuizProblem] { levels.flatMap(\.problems) }
}

// MARK: - Scoring

/// How one problem went.
struct QuizAnswer: Equatable {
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
        case .math, .mixed: return math(l, &r)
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
            let riddles: [(String, String, [String])] = [
                ("A bat and a ball cost $1.10. The bat costs $1 more than the ball. The ball costs…", "5¢", ["10¢", "1¢", "15¢"]),
                ("5 machines make 5 widgets in 5 minutes. How long do 100 machines take to make 100?", "5 min", ["100 min", "20 min", "1 min"]),
                ("A lily pad patch doubles daily and covers the pond on day 48. When was it half?", "Day 47", ["Day 24", "Day 46", "Day 12"]),
                ("You pass the runner in 2nd place. What place are you in now?", "2nd", ["1st", "3rd", "Last"]),
                ("Mary's dad has 5 kids: Nana, Nene, Nini, Nono and…", "Mary", ["Nunu", "Nana", "Nobody"]),
            ]
            let x = r.pick(riddles)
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

    static let spellingWords: [[String]] = [
        ["cat", "dog", "sun", "red", "hat", "fish", "frog", "cake", "tree", "star"],
        ["friend", "because", "school", "little", "people", "happy", "garden", "rabbit", "pencil", "yellow"],
        ["necessary", "separate", "believe", "calendar", "definitely", "library", "February", "beautiful", "neighbor", "rhythm"],
        ["accommodate", "embarrass", "conscience", "millennium", "occurrence", "questionnaire", "maintenance", "privilege", "recommend", "mischievous"],
        ["connoisseur", "liaison", "pharaoh", "bureaucracy", "entrepreneur", "onomatopoeia", "chauffeur", "silhouette", "hemorrhage", "maneuver"],
        ["sesquipedalian", "pusillanimous", "floccinaucinihilipilification", "chiaroscuro", "antidisestablishmentarianism"],
    ]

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

    static let opposites: [[(String, String, [String])]] = [
        [("hot", "cold", ["warm", "sunny", "red"]), ("big", "small", ["huge", "tall", "round"]), ("up", "down", ["over", "top", "high"]), ("happy", "sad", ["glad", "silly", "mad"])],
        [("brave", "scared", ["bold", "strong", "loud"]), ("ancient", "modern", ["old", "dusty", "broken"]), ("quiet", "noisy", ["calm", "soft", "still"])],
        [("generous", "stingy", ["kind", "rich", "giving"]), ("transparent", "opaque", ["clear", "thin", "shiny"]), ("expand", "shrink", ["grow", "stretch", "spread"])],
        [("benevolent", "malicious", ["kind", "charitable", "lenient"]), ("verbose", "concise", ["wordy", "loud", "vague"]), ("candid", "evasive", ["honest", "blunt", "sweet"])],
        [("ephemeral", "enduring", ["fleeting", "brief", "ethereal"]), ("laconic", "garrulous", ["terse", "lazy", "sarcastic"]), ("obsequious", "domineering", ["fawning", "obvious", "slippery"])],
    ]

    static let meanings: [(String, String, [String])] = [
        ("ubiquitous", "found everywhere", ["very rare", "upside down", "very loud"]),
        ("ephemeral", "lasting a short time", ["ghostly", "very old", "magical"]),
        ("cacophony", "a harsh mix of sounds", ["a cough medicine", "a fancy cake", "a large crowd"]),
        ("petrichor", "the smell after rain", ["a rock collector", "a fear of stones", "a gas"]),
        ("sonder", "realizing everyone has a full life", ["a sound wave", "a deep sleep", "a boat part"]),
        ("defenestrate", "throw out a window", ["remove a fence", "lose an election", "unlock a door"]),
        ("perfidious", "untrustworthy", ["perfectly made", "smelly", "very patient"]),
        ("mellifluous", "sweet-sounding", ["full of honey", "very slow", "moldy"]),
    ]

    static func words(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = l.rawValue
        switch (l, r.int(0...2)) {
        case (.phd, _):
            let w = r.pick(spellingWords[5])
            return pick("PhD Bonus", "Which is spelled right?", right: w, wrong: misspell(w, &r), &r)
        case (.kindergarten, 0):
            let rhymes: [(String, String, [String])] = [("cat", "hat", ["dog", "cup", "sun"]), ("bee", "tree", ["bug", "bat", "fly"]), ("cake", "lake", ["cook", "kite", "cup"]), ("star", "car", ["sky", "moon", "stop"]), ("frog", "log", ["fish", "fly", "pond"])]
            let x = r.pick(rhymes)
            return pick("Rhyme Time", "What rhymes with \(x.0)?", right: x.1, wrong: x.2, &r)
        case (_, 0) where level >= 2:
            let x = r.pick(opposites[min(level, 4)])
            return pick("Opposites", "What's the opposite of \"\(x.0)\"?", right: x.1, wrong: x.2, &r)
        case (.college, 1):
            let x = r.pick(meanings)
            return pick("Word Nerd", "What does \"\(x.0)\" mean?", right: x.1, wrong: x.2, &r)
        case (_, 1):
            let w = r.pick(spellingWords[level])
            return pick("Spelling Bee", "Which is spelled right?", right: w, wrong: misspell(w, &r), &r)
        default:
            // Unscramble: tap the letters in order.
            let pool = spellingWords[level].filter { $0.count <= (l == .kindergarten ? 4 : 9) }
            let w = r.pick(pool.isEmpty ? ["frog"] : pool).lowercased()
            return QuizProblem(format: "Unscramble", prompt: "Spell the word", kind: .order(w.map { String($0) }), detail: hint(w))
        }
    }

    static func hint(_ w: String) -> String {
        let hints = ["cat": "it purrs", "dog": "it barks", "sun": "it's in the sky", "red": "a color", "hat": "goes on your head", "fish": "it swims", "frog": "it hops and croaks", "cake": "birthday treat", "tree": "it has leaves", "star": "twinkle twinkle",
                     "friend": "a pal", "school": "where you learn", "little": "tiny", "people": "humans", "happy": "glad", "garden": "where plants grow", "rabbit": "a bunny", "pencil": "you write with it", "yellow": "a color",
                     "believe": "think it's true", "library": "lots of books", "rhythm": "a beat"]
        return "Hint: \(hints[w] ?? "\(w.count) letters")"
    }

    // MARK: Grammar

    /// Sentences with one wrong word: the sentence, the wrong word's index, what it should be.
    static let fixIts: [[(String, Int)]] = [
        [("The cat are sleeping.", 2), ("I has a red ball.", 1), ("She go to school.", 1), ("We is happy today.", 1), ("He have two dogs.", 1)],
        [("The childs played outside.", 1), ("I seen a big bird.", 1), ("She runned to the bus.", 1), ("They was late again.", 1), ("We goed to the park.", 1)],
        [("Their going to the beach.", 0), ("The dog wagged it's tail.", 3), ("Your the best!", 0), ("The team lost there game.", 3), ("I could of won.", 2)],
        [("Less people came this year.", 0), ("Each of the dogs have a bone.", 4), ("The data is clear, and they agrees.", 6), ("Everyone brought their own lunches, irregardless.", 5), ("She did good on the test.", 2)],
        [("Whom is calling, please?", 0), ("If I was you, I'd go.", 2), ("The effect on morale was effected by pay.", 5), ("Between you and I, it's fine.", 3), ("The reason is because it rained.", 3)],
    ]

    static let nouns = ["dog", "table", "city", "pizza", "teacher", "river", "phone", "cloud", "guitar", "idea"]
    static let verbs = ["run", "jump", "sing", "eat", "think", "swim", "write", "laugh", "build", "fly"]
    static let adjectives = ["fuzzy", "loud", "bright", "tiny", "sleepy", "brave", "shiny", "grumpy", "soft", "quick"]
    static let adverbs = ["quickly", "softly", "always", "very", "loudly", "never", "gently", "often", "rarely", "well"]

    static func grammar(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = min(l.rawValue, 4)
        if l == .phd {
            let x = r.pick([("Which is correct?", "The number of fans is growing.", ["The number of fans are growing.", "The amount of fans is growing.", "The number of fan's is growing."]),
                            ("Which is correct?", "Neither of the answers is right.", ["Neither of the answers are right.", "Neither of the answer's is right.", "Neither of the answer is right."]),
                            ("Which is correct?", "I wish it were Friday.", ["I wish it was Friday.", "I wish it is Friday.", "I wish it be Friday."])])
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
        switch r.int(0...2) {
        case 0:
            let (sentence, wrong) = r.pick(fixIts[level])
            let words = sentence.split(separator: " ").map(String.init)
            return QuizProblem(format: "Fix It", prompt: "Tap the word that's wrong", kind: .pick(words, answer: wrong))
        case 1:
            let kinds: [(String, [String])] = [("nouns", nouns), ("verbs", verbs), ("adjectives", adjectives), ("adverbs", adverbs)]
            let k = r.pick(Array(kinds.prefix(min(4, level + 2))))
            let others = kinds.filter { $0.0 != k.0 }.flatMap(\.1)
            return pop("Pop the \(k.0)", yes: k.1, no: others, &r)
        default:
            let plurals: [[(String, String, [String])]] = [
                [("cat", "cats", ["cates", "caties"]), ("box", "boxes", ["boxs", "boxen"]), ("dog", "dogs", ["doges", "dogies"])],
                [("mouse", "mice", ["mouses", "meese"]), ("child", "children", ["childs", "childes"]), ("tooth", "teeth", ["tooths", "toothes"])],
                [("goose", "geese", ["gooses", "geeses"]), ("leaf", "leaves", ["leafs", "leafes"]), ("sheep", "sheep", ["sheeps", "shoop"])],
                [("cactus", "cacti", ["cactuses'", "cactae"]), ("crisis", "crises", ["crisises", "crisii"]), ("phenomenon", "phenomena", ["phenomenons", "phenomenae"])],
                [("criterion", "criteria", ["criterions", "criterias"]), ("alumnus", "alumni", ["alumnuses", "alumnae's"]), ("appendix", "appendices", ["appendixs", "appendixi"])],
            ]
            let x = r.pick(plurals[level])
            return pick("Plurals", "More than one \(x.0)?", right: x.1, wrong: x.2, &r)
        }
    }

    // MARK: Science

    static let planets = ["Mercury", "Venus", "Earth", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune"]
    static let elements: [(String, String)] = [("Oxygen", "O"), ("Gold", "Au"), ("Iron", "Fe"), ("Sodium", "Na"), ("Silver", "Ag"), ("Carbon", "C"), ("Lead", "Pb"), ("Potassium", "K"), ("Helium", "He"), ("Copper", "Cu"), ("Tin", "Sn"), ("Mercury", "Hg"), ("Tungsten", "W")]
    static let mammals = ["whale", "bat", "dolphin", "cow", "mouse", "elephant", "platypus", "seal"]
    static let notMammals = ["shark", "penguin", "frog", "eagle", "lizard", "salmon", "turtle", "octopus"]

    static let facts: [[(String, String, [String])]] = [
        [("What do plants need from the sky?", "Sunlight", ["Snow", "Stars", "Wind"]), ("Ice is water that is…", "frozen", ["boiled", "dirty", "salty"]), ("Which one is a baby frog?", "Tadpole", ["Puppy", "Calf", "Chick"]), ("Bees make…", "honey", ["milk", "silk", "wax paper"])],
        [("What gas do we breathe out?", "Carbon dioxide", ["Oxygen", "Helium", "Gold"]), ("Water turning into vapor is called…", "evaporation", ["freezing", "melting", "erosion"]), ("Which is NOT a state of matter?", "Energy", ["Solid", "Liquid", "Gas"]), ("What pulls things toward Earth?", "Gravity", ["Magnets", "Wind", "Light"])],
        [("The powerhouse of the cell is the…", "mitochondria", ["nucleus", "membrane", "ribosome"]), ("Sound travels fastest through…", "steel", ["air", "water", "a vacuum"]), ("Which planet has the most moons?", "Saturn", ["Earth", "Mars", "Venus"]), ("A food chain starts with…", "producers", ["predators", "decomposers", "herbivores"])],
        [("The pH of pure water is…", "7", ["0", "14", "1"]), ("DNA's shape is a…", "double helix", ["triple loop", "cube", "single strand"]), ("Newton's 3rd law: every action has…", "an equal and opposite reaction", ["a cause", "a mass", "inertia"]), ("Electrons have what charge?", "Negative", ["Positive", "None", "Double"])],
        [("Which particle carries the strong force?", "Gluon", ["Photon", "Neutrino", "Muon"]), ("Absolute zero in °C is about…", "−273", ["−100", "0", "−459"]), ("The speed of light is about… km/s", "300,000", ["30,000", "3,000", "3 million"]), ("Entropy in an isolated system tends to…", "increase", ["decrease", "stay at zero", "reverse"])],
    ]

    static func science(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = min(l.rawValue, 4)
        if l == .phd {
            let x = r.pick([("Roughly how many seconds does sunlight take to reach Earth?", "500", ["8", "60", "5,000"]),
                            ("What fraction of a carbon-14 sample is left after 3 half-lives?", "1/8", ["1/3", "1/6", "1/9"]),
                            ("Which has the most mass?", "A neutron", ["A proton", "An electron", "A photon"])])
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
        switch (l, r.int(0...2)) {
        case (_, 0):
            let x = r.pick(facts[level])
            return pick("Lab Check", x.0, right: x.1, wrong: x.2, &r)
        case (.kindergarten, _), (.elementary, 1):
            return pop("Pop the mammals", yes: mammals, no: notMammals, &r)
        case (.elementary, _):
            let start = r.int(0...4)
            return order("Closest to the Sun first", Array(planets[start..<(start + 4)]))
        case (.middle, 1):
            let e = r.pick(Array(elements.prefix(8)))
            return pick("Element Symbols", "What's the symbol for \(e.0)?", right: e.1, wrong: elements.map(\.1).filter { $0 != e.1 }, &r)
        case (.middle, _):
            let speed = r.int(3...12) * 5, hours = r.int(2...6)
            return number("Speed Math", "A train goes \(speed) km/h for \(hours) hours. How many km?", speed * hours)
        case (.high, 1):
            let e = r.pick(Array(elements.suffix(8)))
            return pick("Element Symbols", "What's the symbol for \(e.0)?", right: e.1, wrong: elements.map(\.1).filter { $0 != e.1 }, &r)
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

    /// Country, capital, continent, latitude, population in millions, difficulty 0–4.
    static let countries: [(String, String, String, Double, Double, Int)] = [
        ("USA", "Washington", "North America", 38.9, 335, 0), ("France", "Paris", "Europe", 48.9, 68, 0), ("Japan", "Tokyo", "Asia", 35.7, 124, 0),
        ("Italy", "Rome", "Europe", 41.9, 59, 0), ("Egypt", "Cairo", "Africa", 30.0, 113, 1), ("Mexico", "Mexico City", "North America", 19.4, 129, 0),
        ("Canada", "Ottawa", "North America", 45.4, 40, 1), ("Australia", "Canberra", "Oceania", -35.3, 27, 2), ("Brazil", "Brasília", "South America", -15.8, 216, 2),
        ("Spain", "Madrid", "Europe", 40.4, 48, 1), ("Germany", "Berlin", "Europe", 52.5, 84, 1), ("India", "New Delhi", "Asia", 28.6, 1430, 1),
        ("China", "Beijing", "Asia", 39.9, 1410, 1), ("Kenya", "Nairobi", "Africa", -1.3, 55, 2), ("Argentina", "Buenos Aires", "South America", -34.6, 46, 2),
        ("Turkey", "Ankara", "Asia", 39.9, 85, 3), ("Nigeria", "Abuja", "Africa", 9.1, 224, 3), ("New Zealand", "Wellington", "Oceania", -41.3, 5, 3),
        ("Switzerland", "Bern", "Europe", 46.9, 9, 3), ("Vietnam", "Hanoi", "Asia", 21.0, 99, 3), ("Peru", "Lima", "South America", -12.0, 34, 2),
        ("Morocco", "Rabat", "Africa", 34.0, 37, 4), ("Kazakhstan", "Astana", "Asia", 51.2, 20, 4), ("Myanmar", "Naypyidaw", "Asia", 19.8, 54, 4),
        ("Bolivia", "Sucre", "South America", -19.0, 12, 4), ("Sri Lanka", "Sri Jayawardenepura Kotte", "Asia", 6.9, 22, 4), ("Tanzania", "Dodoma", "Africa", -6.2, 67, 4),
        ("Norway", "Oslo", "Europe", 59.9, 5.5, 2), ("South Korea", "Seoul", "Asia", 37.6, 52, 1), ("Chile", "Santiago", "South America", -33.4, 20, 3),
    ]

    static func geography(_ l: QuizLevel, _ r: inout SeededRandom) -> QuizProblem {
        let level = min(l.rawValue, 4)
        if l == .phd {
            let x = r.pick([("Which country borders the most other countries?", "China", ["Russia", "Brazil", "Germany"]),
                            ("Which is the only country in 4 hemispheres?", "Kiribati", ["Ecuador", "Indonesia", "Brazil"]),
                            ("Which river flows through the most countries?", "Danube", ["Nile", "Amazon", "Rhine"])])
            return pick("PhD Bonus", x.0, right: x.1, wrong: x.2, &r)
        }
        let pool = countries.filter { $0.5 <= level && $0.5 >= max(0, level - 2) }
        switch (l, r.int(0...2)) {
        case (.kindergarten, 0):
            return pop("Pop the oceans", yes: ["Pacific", "Atlantic", "Indian", "Arctic"], no: ["Sahara", "Amazon", "Everest", "Nile", "Alps", "Asia"], &r)
        case (.kindergarten, 1):
            let x = r.pick([("Where do penguins mostly live?", "Antarctica", ["Africa", "Europe", "Asia"]), ("Which is the biggest?", "Ocean", ["Lake", "Pond", "Puddle"]), ("A map with no N is still pointing north at the…", "top", ["bottom", "left", "middle"])])
            return pick("Map Skills", x.0, right: x.1, wrong: x.2, &r)
        case (.kindergarten, _):
            return order("Smallest first", ["Puddle", "Pond", "Lake", "Ocean"])
        case (_, 0):
            let c = r.pick(pool)
            return pick("Capitals", "What's the capital of \(c.0)?", right: c.1, wrong: pool.filter { $0.0 != c.0 }.map(\.1) + countries.map(\.1), &r)
        case (.elementary, _):
            let c = r.pick(pool)
            return pick("Continents", "Which continent is \(c.0) in?", right: c.2, wrong: ["Europe", "Asia", "Africa", "North America", "South America", "Oceania"], &r)
        case (_, 1):
            let two = r.sample(pool, 2)
            return higher("Which capital is farther north?", (two[0].1, two[0].3), (two[1].1, two[1].3), more: true, &r)
        default:
            if l == .college {
                let two = r.sample(pool, 2)
                return higher("Which country has more people?", (two[0].0, two[0].4), (two[1].0, two[1].4), more: true, &r)
            }
            let four = r.sample(pool, 4).sorted { $0.4 > $1.4 }
            return order("Most people first", four.map(\.0))
        }
    }
}
