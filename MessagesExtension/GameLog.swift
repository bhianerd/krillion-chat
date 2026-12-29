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
    func record(_ player: GameState.Player, game: Game, day: String?, opened: GameState?) -> GameState {
        // A typed score has no puzzle number; if this player already has a game today, it's that one.
        let opened = opened?.game == game ? opened : nil
        let day = day ?? opened?.day
        let already = playedToday(game, by: player.id)
        var target = day ?? game.todayKey(now())
        if let already, day == nil || already.day == game.todayKey(now()) { target = already.day }

        var base = GameState(game: game, day: target)
        if let opened, opened.day == target { base.merge(opened) }
        var entries = load()
        let i = index(of: base, in: &entries)
        entries[i].state.merge(base)
        if !entries[i].state.hasPlayed(player.id) {
            entries[i].state.record(player)
            entries[i].played[player.id] = game.puzzleDate(now())
        } else {
            entries[i].state.fillIn(from: player)
        }
        entries[i].touched = now()
        save(entries)
        return entries[i].state
    }

    /// Today's game, if this player's score is already in it.
    func playedToday(_ game: Game, by id: String) -> GameState? {
        let today = game.puzzleDate(now())
        return load().last { $0.state.game == game && $0.played[id] == today }?.state
    }

    private func index(of state: GameState, in entries: inout [Entry]) -> Int {
        if let i = entries.firstIndex(where: { $0.state.sameGame(as: state) }) { return i }
        entries.append(Entry(state: GameState(game: state.game, day: state.day), touched: now()))
        return entries.count - 1
    }
}

extension GameState {
    func sameGame(as other: GameState) -> Bool { game == other.game && day == other.day }

    /// Adds guesses we're missing from another copy of the same score.
    mutating func fillIn(from p: Player) {
        guard let i = players.firstIndex(where: { $0.id == p.id }), players[i].score == p.score else { return }
        players[i].guesses = players[i].guesses ?? p.guesses
        players[i].rounds = players[i].rounds ?? p.rounds
        players[i].marks = players[i].marks ?? p.marks
        players[i].outOf = players[i].outOf ?? p.outOf
    }

    /// Adds players we don't have yet. Never changes or drops a score that's already here.
    mutating func merge(_ other: GameState) {
        guard sameGame(as: other) else { return }
        for p in other.players {
            record(p)
            fillIn(from: p)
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
        if (/contexto/.test(host)) {
          var all = read('contexto-games-en') || {};
          var id = Object.keys(all).map(Number).filter(isFinite).sort(function (a, b) { return a - b; }).pop();
          var words = (id !== undefined && all[id] && all[id].guessHistory) || [];
          return words.slice().sort(function (a, b) { return a.distance - b.distance; }).slice(0, 8)
            .map(function (w) { return clip(w.word) + '~' + w.distance; }).join('|');
        }
        return '';
      }
    """
}
