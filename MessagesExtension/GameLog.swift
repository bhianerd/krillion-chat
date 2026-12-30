import Foundation

/// This device's copy of each chat's recent games, so a new bubble for a game that's already under way
/// today starts from everyone's scores instead of a blank one.
struct GameLog {
    struct Entry: Codable {
        var state: GameState
        /// Day this device last touched the game (for pruning), and which day each local player played.
        var touched: Date
        var played: [String: String] = [:]
    }

    let chatKey: String
    var defaults: UserDefaults = .standard
    var now: () -> Date = Date.init

    private var storageKey: String { "games.\(chatKey)" }

    private func load() -> [Entry] {
        defaults.data(forKey: storageKey).flatMap { try? JSONDecoder().decode([Entry].self, from: $0) } ?? []
    }

    private func save(_ entries: [Entry]) {
        let cutoff = now().addingTimeInterval(-30 * 86_400)   // MapTap's days have no year, so old ones must go
        let kept = entries.filter { $0.touched > cutoff }.suffix(40)
        if let data = try? JSONEncoder().encode(Array(kept)) { defaults.set(data, forKey: storageKey) }
    }

    /// Folds in a bubble's game and returns it with every score this device knows.
    func merge(_ state: GameState) -> GameState {
        var entries = load()
        let i = index(of: state, in: &entries)
        entries[i].state.merge(state)
        entries[i].touched = now()
        save(entries)
        var merged = entries[i].state
        merged.club = state.club
        return merged
    }

    /// Adds a local player's score. A score already recorded for that game and day stays.
    /// A dle (`game` is `.dles`) says which one; the tapped bubble only counts if it's the same one.
    func record(_ player: GameState.Player, game: Game, day: String?, opened: GameState?, dle: Dle? = nil) -> GameState {
        // A typed score has no puzzle number; if this player already has a game today, it's that one.
        let opened = opened?.game == game && opened?.dle?.id == dle?.id ? opened : nil
        let day = day ?? opened?.day
        let already = playedToday(game, by: player.id, dle: dle)
        var target = day ?? game.todayKey(now())
        if let already, day == nil || already.day == game.todayKey(now()) { target = already.day }

        var base = GameState(game: game, day: target, dle: dle)
        // A numbered puzzle shared today is today's puzzle.
        if target.hasPrefix("#") { base.date = target == opened?.day ? opened?.date : game.puzzleDate(now()) }
        // The tapped bubble may name the same puzzle another way (a typed-in "Dec 11" vs a shared "#149").
        if let opened, opened.sameGame(as: base) { base.merge(opened) }
        var entries = load()
        let i = index(of: base, in: &entries)
        entries[i].state.merge(base)
        if !entries[i].state.hasPlayed(player.id) {
            entries[i].state.record(player)
            entries[i].played[player.id] = game.puzzleDate(now())
        } else {
            entries[i].state.fillIn(from: player)
            entries[i].state.rename(from: player)
        }
        entries[i].touched = now()
        save(entries)
        return entries[i].state
    }

    /// Today's game, if this player's score is already in it.
    func playedToday(_ game: Game, by id: String, dle: Dle? = nil) -> GameState? {
        let today = game.puzzleDate(now())
        return load().last { $0.state.game == game && $0.state.dle?.id == dle?.id && $0.played[id] == today }?.state
    }

    /// Today's game in this chat as far as this device knows: every bubble it has opened or sent, whoever played.
    func today(_ game: Game, dle: Dle? = nil) -> GameState? {
        let today = game.puzzleDate(now())
        return load().last { $0.state.game == game && $0.state.dle?.id == dle?.id && !$0.state.players.isEmpty
            && ($0.state.calendarDay(now: now()) == today || $0.played.values.contains(today)) }?.state
    }

    /// The saved game for this puzzle. If it was saved under both its date and its number, the two are joined.
    private func index(of state: GameState, in entries: inout [Entry]) -> Int {
        let matches = entries.indices.filter { entries[$0].state.sameGame(as: state) }
        guard let i = matches.first else {
            entries.append(Entry(state: GameState(game: state.game, day: state.day, dle: state.dle), touched: now()))
            return entries.count - 1
        }
        for j in matches.dropFirst() {
            entries[i].state.merge(entries[j].state)
            entries[i].played.merge(entries[j].played) { a, _ in a }
            entries[i].touched = max(entries[i].touched, entries[j].touched)
        }
        for j in matches.dropFirst().reversed() { entries.remove(at: j) }
        return i
    }
}

extension GameState {
    /// Same game and same puzzle. A puzzle can be known by its number ("#149") or its date ("2026-12-11",
    /// when the score was typed in or the share had no number): bubbles carry the date of a numbered
    /// puzzle so the two still match.
    func sameGame(as other: GameState) -> Bool {
        guard game == other.game, dle?.id == other.dle?.id else { return false }
        if day == other.day { return true }
        guard let mine = puzzleDay, let theirs = other.puzzleDay else { return false }
        // Two different numbers are two different puzzles, whatever dates they carry.
        if day.hasPrefix("#") && other.day.hasPrefix("#") { return false }
        return mine == theirs
    }

    /// The puzzle's calendar day, when known: the day itself if it's a date, or the date a numbered one carries.
    var puzzleDay: String? {
        if day.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil { return day }
        return day.hasPrefix("#") ? date : nil
    }

    /// The puzzle's calendar day, "2026-12-11", when it can tell. MapTap's "December 7" has no year,
    /// so it's the most recent December 7 (today at the latest).
    func calendarDay(now: Date = Date()) -> String? {
        if let d = puzzleDay { return d }
        guard game == .maptap else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "MMMM d yyyy"
        let today = game.puzzleDate(now)
        guard let year = Int(today.prefix(4)) else { return nil }
        for y in [year, year - 1] {
            guard let d = f.date(from: "\(day) \(y)") else { return nil }
            let iso = game.puzzleDate(d)
            if iso <= today { return iso }
        }
        return nil
    }

    /// The game's day is over, so anyone who hasn't played by now missed it.
    func isOver(now: Date = Date()) -> Bool {
        guard let d = calendarDay(now: now) else { return false }
        return d < game.puzzleDate(now)
    }

    /// Everyone has played, or the day is over and whoever didn't play missed it.
    func isFinished(expected: Int, now: Date = Date()) -> Bool {
        waitingCount(expected: expected) == 0 || isOver(now: now)
    }

    /// How many in the chat missed the day. They place last, with a score of 0.
    func missedCount(expected: Int, now: Date = Date()) -> Int {
        isOver(now: now) ? waitingCount(expected: expected) : 0
    }

    /// Adds guesses we're missing from another copy of the same score.
    mutating func fillIn(from p: Player) {
        guard let i = players.firstIndex(where: { $0.id == p.id }), players[i].score == p.score else { return }
        players[i].guesses = players[i].guesses ?? p.guesses
        players[i].rounds = players[i].rounds ?? p.rounds
        players[i].marks = players[i].marks ?? p.marks
        players[i].outOf = players[i].outOf ?? p.outOf
    }

    /// Takes a player's newer name: someone who was "Player" before setting a name, or who changed it.
    /// The unset default never replaces a real name.
    mutating func rename(from p: Player) {
        guard p.name != Self.unnamed, let i = players.firstIndex(where: { $0.id == p.id }) else { return }
        players[i].name = p.name
    }

    /// The name of someone who hasn't set one.
    static let unnamed = "Player"

    /// Adds players we don't have yet. Never changes or drops a score that's already here.
    mutating func merge(_ other: GameState) {
        guard sameGame(as: other) else { return }
        // The puzzle number is what the game shows, so it wins over a date.
        if !day.hasPrefix("#"), other.day.hasPrefix("#") { day = other.day }
        if day == other.day { date = date ?? other.date }
        // A dle's scoring is learnt from the first share read; keep it once known.
        if var mine = dle ?? other.dle {
            if mine.lo == nil { mine.lo = other.dle?.lo; mine.m = other.dle?.m; mine.t = other.dle?.t }
            dle = mine
        }
        for p in other.players {
            record(p)
            fillIn(from: p)
            rename(from: p)
            if let s = p.stamps, let i = players.firstIndex(where: { $0.id == p.id }) { players[i].stamps = s }
        }
    }
}

extension Game {
    /// The calendar day of the current puzzle. Krillion changes at midnight in New York.
    func puzzleDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        if self == .krillion { f.timeZone = TimeZone(identifier: "America/New_York") }
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

/// Page script that reads what the player typed in each Krillion round.
/// Krillion saves its own name for an answer (`answer`/`displayAnswer`) next to what was typed (`rawAnswer`),
/// and doesn't save tries it turned down, so those are noted as they're answered.
enum KrillionScript {
    static let source = """
      var kcTried = {};
      try { kcTried = JSON.parse(sessionStorage.getItem('kc:tried') || '{}'); } catch (e) {}
      function isSubmit(url, opts) { return /\\/api\\/submit$/.test(String(url)) && !!opts && typeof opts.body === 'string'; }
      // A try counts as wrong only if the site turned it down (not when it suggests a spelling).
      function noteTry(opts, result) {
        try {
          if (!result || result.accepted || result.correction || result.checkSpelling) return;
          var b = JSON.parse(opts.body), word = clip(b.answer);
          if (!b.promptId || !word) return;
          var list = Array.isArray(kcTried[b.promptId]) ? kcTried[b.promptId] : [];
          if (!list.some(function (w) { return w.toLowerCase() === word.toLowerCase(); })) list.push(word);
          kcTried[b.promptId] = list.slice(-4);
          sessionStorage.setItem('kc:tried', JSON.stringify(kcTried));
        } catch (e) {}
      }
      function krillionAnswers() {
        var best = null;
        for (var i = 0; i < localStorage.length; i++) {
          var key = localStorage.key(i);
          if (!key || !/krillion:(game|stats):v1$/.test(key)) continue;
          var g = null, games = [];
          try { g = JSON.parse(localStorage.getItem(key) || 'null'); } catch (e) {}
          if (!g) continue;
          // A finished dive is cleared from game:v1 and kept in the stats' history, by date.
          if (g.history) { for (var d in g.history) games.push({ date: d, results: (g.history[d] || {}).results }); }
          else games.push(g);
          games.forEach(function (x) {
            if (!x.results || !x.results.length) return;
            if (!best || String(x.date) > String(best.date) || (x.date === best.date && x.results.length >= best.results.length)) best = x;
          });
        }
        if (!best) return '';
        function build(max) {
          return best.results.map(function (r) {
            var wrong = (kcTried[r.promptId] || []).slice();
            var typed = clip(r.rawAnswer) || (Number(r.score) ? clip(r.displayAnswer || r.answer) : wrong.pop()) || '—';
            wrong = wrong.filter(function (w) { return w.toLowerCase() !== typed.toLowerCase(); })
              .slice(-3).slice(0, max).map(function (w) { return w.length > 10 ? w.slice(0, 9) + '…' : w; });
            return [typed, Number(r.score) || 0].concat(wrong).join('~');
          }).join('|');
        }
        // Keep the bubble's link small: show fewer tries per round if it's long.
        var max = 3;
        while (max > 0 && build(max).length > 320) max--;
        return build(max);
      }
    """
}

/// Page script that reads the guesses made in the guessing games, from what each site saves.
enum GuessScript {
    static let source = """
      function savedGuesses(host) {
        function read(k) { try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; } }
        if (/globle/.test(host)) {
          var g = read('guesses');
          return ((g && g.countries) || []).slice(-10).map(clip).join('|');
        }
        if (/framed/.test(host)) {
          var f = read('gameData');
          if (!f || !f.guesses) return '';
          return f.guesses.slice(0, (Number(f.currentGuess) || 0) + 1).map(function (t) { return clip(t) || '—'; }).join('|');
        }
        if (/kabloom/.test(host)) return kabloomAnswers();
        if (/contexto/.test(host)) {
          var all = read('contexto-games-en') || {};
          var id = Object.keys(all).map(Number).filter(isFinite).sort(function (a, b) { return a - b; }).pop();
          var words = (id !== undefined && all[id] && all[id].guessHistory) || [];
          return words.slice().sort(function (a, b) { return a.distance - b.distance; }).slice(0, 8)
            .map(function (w) { return clip(w.word) + '~' + w.distance; }).join('|');
        }
        return '';
      }
      // Kabloom lists the climb on its results page, question by question: what you said and how many
      // others said it ("Ring~12667"). The question you went out on has no count: "~-1" after what you
      // said, or "—~-1" when time ran out. Since Dec 26 a perfect climb gets a different page, whose rows
      // give a share instead ("Tuvalu~5%"). If neither layout can be read, Kabloom's saved climb has the words.
      function kabloomAnswers() {
        var rows = Array.prototype.slice.call(document.querySelectorAll('section.climb-list > ol > li'));
        var read = rows.map(function (li) { return kabloomFreeRow(li) || kabloomShareRow(li); });
        if (!read.length || read.indexOf('') >= 0) read = kabloomSaved() || read;
        return read.filter(Boolean).slice(0, 12).join('|');
      }
      function kabloomFreeRow(li) {
        var a = li.querySelector('.free-a');
        if (!a) return '';
        var said = Array.prototype.filter.call(a.childNodes, function (n) { return n.nodeType === 3; })
          .map(function (n) { return n.textContent; }).join(' ').replace(/\\s+/g, ' ');
        var small = a.querySelector('small'), others = small ? Number(small.textContent.replace(/[^0-9]/g, '')) : NaN;
        var out = /\\bout\\b/.test(li.className) || !small;
        if (/time ran out/i.test(said)) said = '';
        return (clip(said) || '—') + '~' + (out ? -1 : (isFinite(others) ? others : -1));
      }
      function kabloomShareRow(li) {
        var a = li.querySelector('.ap-row > span');
        if (!a) return '';
        var said = a.textContent.replace(/\\s+/g, ' ');
        if (/time ran out/i.test(said)) said = '';
        if (!clip(said) || /\\bout\\b/.test(li.className)) return (clip(said) || '—') + '~-1';
        var em = li.querySelector('.ap-row > em'), share = em && em.textContent.match(/<?\\d+(\\.\\d+)?%/);
        return clip(said) + (share ? '~' + share[0] : '');
      }
      // The day on screen, or else the newest finished one.
      function kabloomSaved() {
        var shown = (String(document.title).match(/#(\\d+)/) || [])[1], best = null;
        for (var i = 0; i < localStorage.length; i++) {
          var key = localStorage.key(i);
          if (!/^kb:run:\\d+$/.test(key || '')) continue;
          var run = null;
          try { run = JSON.parse(localStorage.getItem(key) || 'null'); } catch (e) {}
          if (!run || run.phase !== 'done' || !run.said || !run.right) continue;
          if (shown ? String(run.n) === shown : (!best || run.n > best.n)) best = run;
        }
        return best && best.right.map(function (ok, i) {
          var said = clip(best.said[(best.answers || [])[i]]);
          return ok ? said : (said || '—') + '~-1';
        });
      }
    """
}
