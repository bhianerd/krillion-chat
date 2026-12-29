#if TESTER_LOG
import Foundation
import CryptoKit

enum DiveHints {
    static func allowed(_ installation: String) -> Bool {
        let digest = SHA256.hash(data: Data(installation.lowercased().utf8))
            .map { String(format: "%02x", $0) }.joined()
        return ["ab3407451fc11618c54b6e6939ad33d6b60c95a81dfa7f57fdcc050446061891",
                "4709f9b2257c5b61a138a49125450af633576ca8d20d40b949dbf746d4ffd84e"].contains(digest)
    }

    struct Round {
        let prompt: String
        let picks: [String]
        let points: Int
        let source: String
    }

    static func day(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "America/New_York")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    static func load(_ date: String, installation: String) async throws -> [Round] {
        let seed = date + installation
        func fetch(_ base: String, alternate: Bool) async -> [Round] {
            guard let url = URL(string: base + date) else { return [] }
            let session = URLSession(configuration: .ephemeral)
            defer { session.finishTasksAndInvalidate() }
            guard let (data, response) = try? await session.data(for: URLRequest(url: url, timeoutInterval: 5)),
                  (response as? HTTPURLResponse)?.statusCode == 200, response.url == url,
                  data.count < 1_000_000 else { return [] }
            return parse(String(decoding: data, as: UTF8.self), seed: seed, alternate: alternate)
        }
        let primary = await fetch("https://krilliontoday.com/answers/", alternate: false)
        if !primary.isEmpty && !primary.contains(where: { $0.picks.isEmpty }) { return primary }
        try Task.checkCancellation()
        let backup = await fetch("https://krillionworld.com/official-answers/", alternate: true)
        let rounds = merge(primary, backup)
        guard rounds.contains(where: { !$0.picks.isEmpty }) else { throw URLError(.cannotParseResponse) }
        return rounds
    }

    static func merge(_ primary: [Round], _ backup: [Round]) -> [Round] {
        if primary.isEmpty { return backup }
        func key(_ text: String) -> String { text.lowercased().filter { $0.isLetter || $0.isNumber } }
        return primary.enumerated().map { index, round in
            guard round.picks.isEmpty, backup.indices.contains(index),
                  key(round.prompt) == key(backup[index].prompt) else { return round }
            return backup[index]
        }
    }

    // Read only the public prompt headings and scored answers. Never render remote HTML.
    static func parse(_ html: String, seed: String, alternate: Bool = false) -> [Round] {
        func clean(_ text: String) -> String {
            var value = text.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
            for (entity, character) in [("&#x27;", "'"), ("&#39;", "'"), ("&quot;", "\""), ("&amp;", "&"), ("&nbsp;", " "), ("&rsquo;", "’"), ("&ldquo;", "“"), ("&rdquo;", "”")] {
                value = value.replacingOccurrences(of: entity, with: character)
            }
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // Keep the daily mix stable across reopens, without sending the seed to the guide.
        func rank(_ key: String) -> UInt64 {
            SHA256.hash(data: Data((seed + "|" + key).utf8)).prefix(8).reduce(0) { ($0 << 8) | UInt64($1) }
        }
        let deep = 2 + Int(rank("count") % 3)
        let tiers = [30] + Array(repeating: 85, count: deep) + Array(repeating: 60, count: 6 - deep)
        let order = (0..<7).sorted { rank("round\($0)") < rank("round\($1)") }
        var rounds = [Round]()
        for block in html.components(separatedBy: "<h2").dropFirst() {
            guard let start = block.firstIndex(of: ">"), let end = block.range(of: "</h2>"),
                  start < end.lowerBound else { continue }
            let heading = clean(String(block[block.index(after: start)..<end.lowerBound]))
            let prefix = "Prompt \(rounds.count + 1): "
            guard heading.hasPrefix(prefix), rounds.count < 7 else { continue }
            let prompt = String(heading.dropFirst(prefix.count))
            let target = tiers[order[rounds.count]]
            var choices = [Int: [String]]()
            if alternate {
                for item in block.components(separatedBy: "<li><strong>").dropFirst() {
                    guard let end = item.range(of: "</strong>") else { continue }
                    let label = item[end.upperBound...]
                    let score: Int
                    if label.hasPrefix(" (Deep Cut, 85 points)") { score = 85 }
                    else if label.hasPrefix(" (Rare, 60 points)") { score = 60 }
                    else if label.hasPrefix(" (Schooler, 30 points)") { score = 30 }
                    else { continue }
                    let answer = clean(String(item[..<end.lowerBound]))
                    if (1...70).contains(answer.count) { choices[score, default: []].append(answer) }
                }
            } else {
                for row in block.components(separatedBy: "<tr>").dropFirst() {
                    let cells = row.components(separatedBy: "</td>")
                    guard cells.count >= 4, let score = Int(clean(cells[2])),
                          [30,60,85].contains(score) else { continue }
                    let answer = clean(cells[0])
                    if (1...70).contains(answer.count) { choices[score, default: []].append(answer) }
                }
            }
            guard (5...240).contains(prompt.count) else { return [] }
            let score = [target,60,85,30].first(where: { choices[$0] != nil }) ?? 0
            let answers = choices[score] ?? []
            let picks = answers.sorted { rank($0) < rank($1) }
            rounds.append(Round(prompt: prompt, picks: Array(picks.prefix(3)), points: score,
                                source: alternate ? "Krillion World" : "Krillion Today"))
        }
        return rounds.count == 7 ? rounds : []
    }

    // Isolated WebKit world. Only the matched round number leaves the page.
    static let watch = """
    if (location.hostname !== 'krillion.io' && location.hostname !== 'www.krillion.io') return;
    globalThis.hintObserver?.disconnect();
    const norm = s => s.toLowerCase().replace(/[^a-z0-9]/g, '');
    const keys = prompts.map(norm);
    let last = -2;
    function match() {
        const text = norm(document.body.innerText);
        const hits = keys.map((k,i) => k && text.includes(k) ? i : -1).filter(i => i >= 0);
        const round = hits.length === 1 ? hits[0] : -1;
        if (round !== last) window.webkit.messageHandlers.diveRound.postMessage(last = round);
    }
    globalThis.hintObserver = new MutationObserver(match);
    globalThis.hintObserver.observe(document.body, {childList:true, subtree:true, characterData:true});
    match();
    """
}
#endif
