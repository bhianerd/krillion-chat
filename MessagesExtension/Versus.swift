import Foundation

/// A MapTap Versus match between two people in the chat, carried in its bubble.
///
/// MapTap Versus (maptap.gg/versus) is a 1v1: one player starts a challenge against a named
/// player, both play the same places, and MapTap scores it (and moves their Elo). It needs a
/// free MapTap account. In the chat it goes:
///
/// 1. Abs sends a challenge bubble with their MapTap name.
/// 2. Sam taps it: the app opens `maptap.gg/versus?challenge=<Abs>`, MapTap's own
///    "challenge this player" screen. Sam plays first; the app catches the score and the
///    match id as MapTap submits it, and Sam sends it back: "Abs, your turn".
/// 3. Abs taps it: the app opens that match. Abs plays, MapTap answers with both scores and
///    the winner, and the bubble shows who won.
struct VersusMatch: Codable, Equatable {
    struct Side: Codable, Equatable, Identifiable {
        var id: String          // Messages participant id
        var name: String        // name in the app
        var mt: String?         // MapTap nickname
        var score: Int?
        var rounds: [Int]?
    }

    var v = 1
    /// Ties every update of one match to the same bubble.
    var key: String
    /// MapTap's match id, once the first player has played.
    var challenge: String?
    /// `sides[0]` sent the challenge.
    var sides: [Side]
    /// The winner's participant id, or "draw". Set from MapTap's own verdict when we have it.
    var winner: String?

    static let draw = "draw"

    init(key: String = VersusMatch.newKey(), challenge: String? = nil, sides: [Side], winner: String? = nil) {
        self.key = key
        self.challenge = challenge
        self.sides = sides
        self.winner = winner
    }

    static func newKey() -> String { String(UUID().uuidString.prefix(8)).lowercased() }

    var host: Side { sides[0] }
    func side(_ id: String) -> Side? { sides.first { $0.id == id } }
    func other(than id: String) -> Side? { sides.first { $0.id != id } }

    var isFinished: Bool { winner != nil || (sides.count == 2 && sides.allSatisfy { $0.score != nil }) }

    /// Who's ahead, once it's finished: MapTap's verdict first (it breaks ties), then the scores.
    var winnerID: String? {
        if let winner { return winner }
        guard isFinished, let a = sides[0].score, let b = sides[1].score else { return nil }
        return a == b ? Self.draw : (a > b ? sides[0].id : sides[1].id)
    }

    enum Turn: Equatable {
        /// Nobody has picked it up yet. The host waits; anyone else can accept.
        case open
        /// Someone has played; this player is up.
        case yourTurn
        /// This player has played and is waiting for the other.
        case waiting
        /// Two other people are playing it.
        case watching
        case finished
    }

    func turn(for id: String) -> Turn {
        if isFinished { return .finished }
        let me = side(id)
        if me?.score != nil { return .waiting }
        if challenge == nil {
            // Only the host's invite is out: the host waits, anyone else accepts.
            return me == nil ? .open : .waiting
        }
        // A match is under way: it's yours if you're the one it's waiting on.
        if me != nil { return .yourTurn }
        return sides.count < 2 ? .yourTurn : .watching
    }

    /// Where to send this player in MapTap.
    func playURL(for id: String) -> URL {
        switch turn(for: id) {
        case .open:
            // MapTap's own "challenge this player" screen, aimed at the host.
            if let mt = host.mt {
                var c = URLComponents(string: "https://maptap.gg/versus")!
                c.queryItems = [URLQueryItem(name: "challenge", value: mt)]
                return c.url!
            }
            return Self.hub
        case .yourTurn:
            if let challenge {
                var c = URLComponents(string: "https://maptap.gg/adventures")!
                c.queryItems = [URLQueryItem(name: "gametype", value: "versus"), URLQueryItem(name: "challengeId", value: challenge)]
                return c.url!
            }
            return Self.hub
        default:
            return Self.hub
        }
    }

    static let hub = URL(string: "https://maptap.gg/versus")!

    /// Adds what MapTap reported when this player's score went in, and returns the updated match.
    func adding(_ played: VersusPlay, me: Side) -> VersusMatch {
        var m = self
        if m.challenge == nil { m.challenge = played.challenge }
        var mine = m.side(me.id) ?? me
        mine.name = me.name
        mine.mt = played.me ?? me.mt ?? mine.mt
        mine.score = played.score
        mine.rounds = played.rounds
        if let i = m.sides.firstIndex(where: { $0.id == me.id }) { m.sides[i] = mine } else { m.sides.append(mine) }
        // MapTap also told us the other score and who won (only for whoever plays second).
        if let theirs = played.theirScore, let j = m.sides.firstIndex(where: { $0.id != me.id }), m.sides[j].score == nil {
            m.sides[j].score = theirs
        }
        switch played.outcome {
        case .won: m.winner = me.id
        case .lost: m.winner = m.other(than: me.id)?.id
        case .draw: m.winner = Self.draw
        case nil: break
        }
        return m
    }

    /// "Sam beats Abs 907 to 884"
    var headline: String {
        guard let w = winnerID else {
            let played = sides.filter { $0.score != nil }.map(\.name)
            if played.isEmpty { return "\(host.name) wants a MapTap Versus" }
            let up = sides.first { $0.score == nil }?.name
            return "\(played[0]) played. \(up.map { "\($0), your turn" } ?? "Your turn")"
        }
        let a = sides[0], b = sides.count > 1 ? sides[1] : sides[0]
        if w == Self.draw { return "\(a.name) and \(b.name) draw \(score(a)) to \(score(b))" }
        let top = w == a.id ? a : b, low = w == a.id ? b : a
        return "\(top.name) beats \(low.name) \(score(top)) to \(score(low))"
    }

    private func score(_ s: Side) -> String { s.score.map { $0.formatted() } ?? "?" }

    func sameMatch(as other: VersusMatch) -> Bool { key == other.key }

    // MARK: URL-safe encoding (same scheme as GameState)

    func encoded() -> String {
        let data = (try? JSONEncoder().encode(self)) ?? Data()
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(encoded: String) {
        var b64 = encoded.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64),
              let match = try? JSONDecoder().decode(VersusMatch.self, from: data), !match.sides.isEmpty else { return nil }
        self = match
    }

    /// The bubble's link: MapTap Versus itself for friends without the app, `vs` for those with it.
    var url: URL {
        var c = URLComponents(url: Self.hub, resolvingAgainstBaseURL: false)!
        c.queryItems = [URLQueryItem(name: "vs", value: encoded())]
        return c.url!
    }

    static func from(_ url: URL) -> VersusMatch? {
        guard let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "vs" })?.value else { return nil }
        return VersusMatch(encoded: value)
    }
}

/// What the MapTap page reported when a Versus score went in.
struct VersusPlay: Equatable {
    enum Outcome: Equatable { case won, lost, draw }
    var challenge: String
    var score: Int
    var rounds: [Int]?
    /// This player's MapTap nickname, when the page knows it.
    var me: String?
    /// The other player's MapTap nickname.
    var opponent: String?
    /// Only for whoever plays second: MapTap answers with both scores and the verdict.
    var theirScore: Int?
    var outcome: Outcome?

    /// Reads the hook's message (see `VersusScript`).
    init?(_ body: [String: Any]) {
        guard let challenge = body["challenge"] as? String, !challenge.isEmpty,
              let score = (body["score"] as? NSNumber)?.intValue else { return nil }
        self.challenge = challenge
        self.score = score
        rounds = (body["rounds"] as? [NSNumber])?.map(\.intValue)
        me = (body["me"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        opponent = (body["opponent"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        guard let result = body["result"] as? String, !result.isEmpty else { return }
        let challenger = body["callerIsChallenger"] as? Bool ?? false
        let c = (body["challengerScore"] as? NSNumber)?.intValue, o = (body["opponentScore"] as? NSNumber)?.intValue
        theirScore = challenger ? o : c
        // MapTap: CHALLENGER_WIN / OPPONENT_WIN, anything else is a draw. A tiebreak names a winner too.
        let upper = result.uppercased()
        if upper == "CHALLENGER_WIN" { outcome = challenger ? .won : .lost }
        else if upper == "OPPONENT_WIN" { outcome = challenger ? .lost : .won }
        else { outcome = .draw }
    }

    init(challenge: String, score: Int, rounds: [Int]? = nil, me: String? = nil, opponent: String? = nil, theirScore: Int? = nil, outcome: Outcome? = nil) {
        self.challenge = challenge; self.score = score; self.rounds = rounds; self.me = me
        self.opponent = opponent; self.theirScore = theirScore; self.outcome = outcome
    }
}

/// Injected into maptap.gg. It watches MapTap's own Versus client for two things:
/// your MapTap nickname (once you're signed in), and the moment a Versus score is submitted,
/// with MapTap's reply. Nothing is changed or sent anywhere but the app.
enum VersusScript {
    static let source = """
    (function () {
      if (!/maptap/.test(location.hostname) || window.__kcVersus) return; window.__kcVersus = true;
      function post(m) { try { window.webkit.messageHandlers.shared.postMessage(m); } catch (e) {} }
      var lastNick = '';
      function num(v) { var n = Number(v); return isFinite(n) ? Math.round(n) : null; }
      function wrap() {
        var s = window.versusService;
        if (s && typeof s.submitChallengeScore === 'function' && !s.submitChallengeScore.__kc) {
          var real = s.submitChallengeScore;
          var hooked = function (challengeId, score, rounds) {
            var sent = real.apply(this, arguments);
            try {
              Promise.resolve(sent).then(function (r) {
                r = r || {};
                var opp = window._versusOpponentInfo || {};
                post({ versus: 'played', challenge: String(challengeId || ''), score: num(score),
                  rounds: (rounds || []).map(function (x) { return num(x && x.score); }).filter(function (x) { return x !== null; }),
                  me: String(window._versusNickname || ''), opponent: String(opp.opponentNickname || ''),
                  result: r.result ? String(r.result) : '', callerIsChallenger: r.callerIsChallenger === true,
                  challengerScore: num(r.challengerScore), opponentScore: num(r.opponentScore) });
              }).catch(function () {});
            } catch (e) {}
            return sent;
          };
          hooked.__kc = true;
          s.submitChallengeScore = hooked;
        }
        var nick = window._versusNickname;
        if (nick && nick !== lastNick) { lastNick = nick; post({ versus: 'me', me: String(nick) }); }
      }
      setInterval(wrap, 700);
      wrap();
    })();
    """
}
