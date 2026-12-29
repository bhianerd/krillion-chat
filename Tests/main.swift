// Run with scripts/test.sh (on the Mac, no simulator).
import Foundation
import JavaScriptCore

var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok   \(what)" : "FAIL \(what)"); if !ok { failed += 1 } }

let suite = "kc.tests"
let defaults = UserDefaults(suiteName: suite)!
defaults.removePersistentDomain(forName: suite)
var clock = ISO8601DateFormatter().date(from: "2026-12-09T18:00:00Z")!
let log = GameLog(chatKey: "a", defaults: defaults, now: { clock })
func p(_ id: String, _ score: Int) -> GameState.Player { .init(id: id, name: id, score: score) }

_ = log.record(p("me", 664), game: .maptap, day: "December 9", opened: nil)
_ = log.merge(GameState(game: .maptap, day: "December 9", players: [p("me", 664), p("sam", 712)]))
var s = log.record(p("me", 900), game: .maptap, day: "December 9", opened: nil)
check(s.players.map(\.score) == [664, 712], "resending keeps everyone and the first score")
check(log.record(p("me", 1), game: .maptap, day: nil, opened: nil).players.map(\.score) == [664, 712], "typing a score later keeps the first one")
s = log.merge(GameState(game: .maptap, day: "December 9", players: [p("me", 5), p("kim", 300)]))
check(s.players.map(\.score) == [664, 712, 300], "a reset bubble adds new players without dropping scores")
check(log.playedToday(.maptap, by: "me")?.day == "December 9" && log.playedToday(.maptap, by: "sam") == nil, "played today is per player")
check(log.playedToday(.krillion, by: "me") == nil, "other games aren't affected")
check(GameLog(chatKey: "b", defaults: defaults, now: { clock }).playedToday(.maptap, by: "me") == nil, "other chats aren't affected")
_ = log.record(p("me", 255), game: .krillion, day: "2026-12-09", opened: nil)
check(log.record(p("me", 1), game: .krillion, day: "#146", opened: nil).players.map(\.score) == [255], "typed first, then shared")
let friend = GameState(game: .kabloom, day: "#12", players: [p("sam", 4)])
check(log.record(p("me", 6), game: .kabloom, day: nil, opened: friend).players.map(\.score) == [4, 6], "joining a friend's bubble keeps their score")
clock = ISO8601DateFormatter().date(from: "2026-12-10T05:30:00Z")!   // 12:30 am New York
check(log.playedToday(.krillion, by: "me") == nil, "Krillion's new puzzle opens at New York midnight")
clock = clock.addingTimeInterval(86_400)
check(log.record(p("me", 70), game: .maptap, day: "December 11", opened: nil).players.map(\.score) == [70], "a new day starts fresh")

defaults.set(Data("not json".utf8), forKey: "games.broken")
let broken = GameLog(chatKey: "broken", defaults: defaults, now: { clock })
check(broken.playedToday(.maptap, by: "me") == nil && broken.record(p("me", 5), game: .maptap, day: "December 11", opened: nil).players.count == 1, "damaged saved games don't break anything")

// Krillion: what the player typed. Field names are from krillion.io's own save-file check.
let js = JSContext()!
js.evaluateScript("""
var store = {}; function mk() { var d = {}; return { getItem: k => k in d ? d[k] : null, setItem: (k, v) => { d[k] = v; }, key: i => Object.keys(d)[i], get length() { return Object.keys(d).length; } }; }
var localStorage = mk(), sessionStorage = mk();
function clip(v) { return String(v == null ? '' : v).replace(/[|~]/g, ' ').trim().slice(0, 18); }
""" + KrillionScript.source + """
localStorage.setItem('old:krillion:game:v1', JSON.stringify({date:'2026-12-08',results:[{rawAnswer:'stale',score:10}]}));
localStorage.setItem('krillion:game:v1', JSON.stringify({date:'2026-12-09',results:[
 {promptId:'a',rawAnswer:'nyc',answer:'new york city',displayAnswer:'New York City',tier:'plankton',score:10},
 {promptId:'b',rawAnswer:null,answer:null,tier:null,score:0},
 {promptId:'c',rawAnswer:'blorp',answer:null,tier:null,score:0},
 {promptId:'d',rawAnswer:null,answer:null,tier:null,score:0}]}));
function tryIt(id, word, result) { noteTry({body: JSON.stringify({promptId: id, answer: word})}, result); }
tryIt('a', 'whale', {accepted: false}); tryIt('a', 'Whale', {accepted: false}); tryIt('a', 'shark|fin', {accepted: false});
tryIt('a', 'nycc', {correction: 'nyc'}); tryIt('a', 'nyc', {accepted: true});
tryIt('b', 'dragon', {accepted: false}); tryIt('b', 'unicorn', {accepted: false});
tryIt('c', 'blorp', {accepted: false});
""")
let krill = js.evaluateScript("krillionAnswers()").toString()!
check(krill == "nyc~10~whale~shark fin|unicorn~0~dragon|blorp~0|—~0", "Krillion shows what was typed, with wrong tries")
js.evaluateScript("for (var id of ['a','b','c','d']) for (var i = 0; i < 5; i++) tryIt(id, 'extraordinarily' + i, {accepted: false});")
let long = js.evaluateScript("krillionAnswers()").toString()!
check(Guesses.decode(long).allSatisfy { $0.tries.count <= 3 && $0.tries.allSatisfy { $0.count <= 10 } }, "at most 3 tries a round, long words cut")
let d = Guesses.decode(krill)
check(d[0].place == "nyc" && d[0].km == 10 && d[0].tries == ["whale", "shark fin"] && d[2].tries.isEmpty, "wrong tries read back")
check(Guesses.decode("Osaka~150|Perth~0")[0].km == 150, "MapTap guesses still read")
check(Guesses.withoutTries(krill) == "nyc~10|unicorn~0|blorp~0|—~0", "wrong tries can be dropped")
let heavy = String(repeating: "extraordinary word~100~elephants~crocodile~butterfly|", count: 7)
let crowd = GameState(game: .krillion, day: "#147", players: (0..<12).map { .init(id: UUID().uuidString, name: "Player \($0)", score: 500, marks: "🫧🐟🦑🫧🤡🐟🌟", guesses: String(heavy.dropLast())) })
let link = GameLink.url(for: crowd)
check(link.absoluteString.count <= 5000 && GameLink.state(from: link)?.players.count == 12, "a big group's link stays under 5,000 (\(link.absoluteString.count))")
check(js.exception == nil, "Krillion script runs cleanly")

defaults.removePersistentDomain(forName: suite)
exit(failed == 0 ? 0 : 1)
