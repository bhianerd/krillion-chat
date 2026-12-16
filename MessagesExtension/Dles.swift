import Foundation

/// One of the daily games listed on dles.aukspot.com, picked by the player. The bubble carries it,
/// so friends land in the same game, and only the same dle on the same day counts as one game.
struct Dle: Codable, Equatable {
    /// The game's name, "Worldle".
    var n: String
    /// Where it's played, "https://worldle.teuteuf.fr/".
    var u: String
    /// Fewer is better (guesses, tries). Set once a score has been read.
    var lo: Bool?
    /// Fewer is better: the most guesses allowed (more is a miss, "X/6").
    /// More is better: how many there were to get ("8/10").
    var m: Int?

    /// The list of games to pick from.
    static let directory = URL(string: "https://dles.aukspot.com/")!
    static let directoryHost = "dles.aukspot.com"

    var url: URL? { URL(string: u) }
    /// "worldle.teuteuf.fr", "nytimes.com/games/wordle": the same game whatever page of it you're on.
    var id: String { Self.id(for: url) }
    var host: String { Self.bareHost(url) }

    init(n: String, u: String, lo: Bool? = nil, m: Int? = nil) {
        self.n = n; self.u = u; self.lo = lo; self.m = m
    }

    /// The dle a page belongs to, named by the link the player tapped (or after its address).
    init(url: URL, name: String? = nil) {
        var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) ?? URLComponents()
        parts.query = nil
        parts.fragment = nil
        let clean = name.map(Self.tidyName) ?? ""
        self.init(n: clean.isEmpty ? Self.guessName(url) : clean, u: parts.url?.absoluteString ?? url.absoluteString)
    }

    static func isDirectory(_ url: URL) -> Bool { url.host?.lowercased() == directoryHost }

    /// The same game's site (any page of it).
    func sameSite(_ url: URL) -> Bool { !host.isEmpty && Self.bareHost(url) == host }

    static func bareHost(_ url: URL?) -> String {
        let h = url?.host?.lowercased() ?? ""
        return h.hasPrefix("www.") ? String(h.dropFirst(4)) : h
    }

    static func id(for url: URL?) -> String {
        var path = url?.path.lowercased() ?? ""
        for tail in ["/index.html", "/index.htm", "/"] where path.hasSuffix(tail) { path.removeLast(tail.count) }
        return bareHost(url) + path
    }

    /// "worldle.teuteuf.fr" -> "Worldle", "nytimes.com/games/wordle/index.html" -> "Wordle", "jackli.gg/chessle" -> "Chessle".
    static func guessName(_ url: URL) -> String {
        let skip: Set<String> = ["", "index.html", "index.htm", "game", "games", "daily", "play", "en", "today"]
        let fromPath = url.pathComponents.filter { !skip.contains($0.lowercased()) && $0 != "/" }.last
        let hostWords = bareHost(url).split(separator: ".").map(String.init).filter { !["play", "app", "game"].contains($0) }
        let raw = fromPath ?? hostWords.first ?? "Dle"
        let words = raw.replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "_", with: " ")
        return tidyName(words.prefix(1).uppercased() + words.dropFirst())
    }

    /// One short line: link text can carry a description or extra spaces.
    static func tidyName(_ s: String) -> String {
        let line = s.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? ""
        return String(line.split(separator: " ").joined(separator: " ").prefix(28))
    }

    // MARK: Scores

    var lowerIsBetter: Bool { lo ?? false }

    func isMiss(_ score: Int) -> Bool {
        guard lo == true, let m else { return false }
        return score > m
    }

    /// "3/6", "X/6", "4 tries", "8/10", "1,250"
    func format(_ score: Int) -> String {
        if lo == true {
            if let m { return isMiss(score) ? "X/\(m)" : "\(score)/\(m)" }
            return "\(score) tr\(score == 1 ? "y" : "ies")"
        }
        if let m { return "\(score)/\(m)" }
        return score.formatted()
    }

    func gotIt(_ score: Int) -> String {
        isMiss(score) ? "Got it! Missed this one" : "Got it! \(format(score))"
    }
}

extension ShareParser {
    /// Best effort at any dle's share text. Most say something like
    ///
    ///     Wordle 1,642 4/6             (guesses out of the most allowed: fewer is better, X is a miss)
    ///     #Worldle #1234 (16.12.2026) 3/6 (100%)
    ///     I scored 1,250 points        (points: more is better)
    ///     got it in 12 guesses
    ///     🟨🟨🟨🟨                      (a grid with no number: one row per try)
    ///
    /// Three of the club's own games show up on dles too; their own readers are used for those.
    static func dle(_ text: String, dle: Dle) -> Capture? {
        let text = String(text.prefix(2_000))
        if let own = ownGame(dle), let c = own.parse(text) {
            var picked = dle
            picked.lo = !own.higherIsBetter
            picked.m = own == .framed ? 6 : own == .kabloom ? c.outOf : nil
            return Capture(game: .dles, day: c.day, score: c.score, rounds: c.rounds, marks: c.marks, outOf: c.outOf, dle: picked)
        }
        let rows = gridRows(text)
        let marks = rows.isEmpty ? nil : String(rows.suffix(10).map(rowMark).joined())
        var picked = dle
        func done(_ score: Int, lo: Bool, m: Int? = nil, day: String? = nil) -> Capture {
            picked.lo = lo
            picked.m = m
            return Capture(game: .dles, day: day ?? puzzleNumber(text), score: score, marks: marks, dle: picked)
        }

        // "4/6", "X/6", "8/10": not a date (12/16/2026) or a time.
        if let f = firstMatch(text, #"(?<![\w/.:])(X|\d{1,2})\s*/\s*(\d{1,2})(?![\d/.:])"#),
           let m = Int(f.groups[1]), (2...30).contains(m) {
            let n = Int(f.groups[0]) ?? m + 1
            if n <= m + 1 {
                // Points words or a row per question mean it's right answers; otherwise it's guesses (fewer wins).
                let says = { (p: String) in text.range(of: p, options: [.regularExpression, .caseInsensitive]) != nil }
                let isGuesses = Int(f.groups[0]) == nil
                    || (!says(#"\b(correct|right|points?|pts|score)\b"#) && rows.count != m
                        && (says(#"\b(guess|guesses|tries|attempts?)\b"#) || m <= 8))
                if isGuesses { return done(n, lo: true, m: m, day: numberBefore(f.range, in: text)) }
                if n <= m { return done(n, lo: false, m: m, day: numberBefore(f.range, in: text)) }
            }
        }
        if let p = firstMatch(text, #"([\d][\d,]*)\s*(?:points|pts|pt)\b"#) ?? firstMatch(text, #"\b(?:score|points)\s*(?:of|:|=)?\s*([\d][\d,]*)"#),
           let n = Int(p.groups[0].replacingOccurrences(of: ",", with: "")) {
            return done(n, lo: false)
        }
        if let g = firstMatch(text, #"\bin\s+(\d{1,4})\s+(?:guess|tr(?:y|ies)|attempt|move|step|click|hint)"#), let n = Int(g.groups[0]) {
            return done(n, lo: true)
        }
        if let e = firstMatch(text, #"=\s*(\d{1,3})\b"#), !rows.isEmpty, let n = Int(e.groups[0]) {
            return done(n, lo: true)
        }
        if !rows.isEmpty { return done(rows.count, lo: true) }
        return nil
    }

    /// One of the club's own games, listed on dles under its own address.
    static func ownGame(_ dle: Dle) -> Game? {
        Game.allCases.first { !$0.isNative && $0 != .dles && (dle.host == $0.host || dle.host.hasSuffix("." + $0.host)) }
    }

    private static let tiles: Set<Character> = ["🟩", "🟨", "⬛", "⬜", "🟥", "🟦", "🟪", "🟧", "🟫", "🔵", "🟡", "🟢", "🔴", "🟠", "🟣", "⚫", "⚪"]

    /// Lines that are just a row of coloured tiles: one per try in most dles.
    static func gridRows(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline).compactMap { line -> String? in
            let tilesOnly = line.filter { tiles.contains($0) }
            guard tilesOnly.count >= 2, !line.contains(where: { $0.isLetter || $0.isNumber }) else { return nil }
            return String(tilesOnly)
        }
    }

    /// One emoji per row for the bubble: the row's colour if it's all one, 🟨 if it came close, ⬛ if not.
    static func rowMark(_ row: String) -> String {
        guard let first = row.first else { return "" }
        if row.allSatisfy({ $0 == first }) { return String(first) }
        return row.contains(where: { "🟩🟨🟢🟡".contains($0) }) ? "🟨" : "⬛"
    }

    /// "#1234" anywhere, as the puzzle's number.
    static func puzzleNumber(_ text: String) -> String? {
        guard let m = firstMatch(text, #"#\s?(\d[\d,]{0,7})"#) else { return nil }
        let n = m.groups[0].replacingOccurrences(of: ",", with: "")
        return n.isEmpty ? nil : "#\(n)"
    }

    /// The puzzle's number: "#1234", or the number just before the score on its line ("Wordle 1,642 4/6").
    private static func numberBefore(_ range: Range<String.Index>, in text: String) -> String? {
        if let n = puzzleNumber(text) { return n }
        let lineStart = text[..<range.lowerBound].lastIndex(where: \.isNewline).map { text.index(after: $0) } ?? text.startIndex
        let before = String(text[lineStart..<range.lowerBound])
        guard let m = firstMatch(before, #"(?<![\d.,/-])(\d{1,3}(?:,\d{3})+|\d{2,6})\s*$"#) else { return nil }
        return "#" + m.groups[0].replacingOccurrences(of: ",", with: "")
    }

    private static func firstMatch(_ text: String, _ pattern: String) -> (range: Range<String.Index>, groups: [String])? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let whole = Range(m.range, in: text) else { return nil }
        let groups = (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        return (whole, groups)
    }
}

/// Page script for the dles list: notes the name of the game the player taps, so the bubble can say "Worldle".
enum DlesScript {
    static let source = """
    (function () {
      if (location.hostname !== '\(Dle.directoryHost)') return;
      document.addEventListener('click', function (e) {
        try {
          var a = e.target && e.target.closest ? e.target.closest('a[href]') : null;
          if (!a || !/^https?:/.test(a.href) || a.hostname === location.hostname) return;
          var name = (a.getAttribute('title') || a.innerText || a.textContent || '').trim();
          window.webkit.messageHandlers.shared.postMessage({ dlePick: name.slice(0, 120), url: a.href });
        } catch (x) {}
      }, true);
    })();
    """
}
