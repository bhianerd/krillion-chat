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

// Kabloom's share text.
func kabloom(_ s: String) -> String { ShareParser.kabloom(s).map { "\($0.day ?? "-") \($0.score)/\($0.outOf ?? 0) \($0.marks ?? "-")" } ?? "nil" }
check(kabloom("Kabloom #46 · 2/8\n🟩🟩💥⬛⬛⬛⬛⬛\nkabloom.io") == "#46 2/8 🟩🟩💥⬛⬛⬛⬛⬛", "Kabloom squares")
check(kabloom("Kabloom #46 · 8/8 on the 2nd try\n🟩💥⬛⬛⬛⬛⬛⬛\n🟩🟩🟩🟩🟩🟩🟩🟩\nkabloom.io") == "#46 8/8 🟩🟩🟩🟩🟩🟩🟩🟩", "Kabloom second try")
check(kabloom("Kabloom #46 · Golden Summit · 1,240 m · 8 of 8 · kabloom.io") == "#46 8/8 -", "Kabloom Golden Summit")
check(kabloom("Kabloom #46 · 5 of 8 · kabloom.io") == "#46 5/8 -", "Kabloom picture share")
check(kabloom("Kabloom #40 · 5 out of 7") == "#40 5/7 -" && kabloom("Kabloom #50 · 10/12") == "#50 10/12 -", "any number of questions up to 12")
check(kabloom("Kabloom #46 🌋\n🟩🟩💥⬛⬛⬛⬛⬛") == "#46 2/8 🟩🟩💥⬛⬛⬛⬛⬛", "squares alone; a miss isn't a point")
check(kabloom("Kabloom 12/10/2026") == "nil" && kabloom("Add me on Kabloom!") == "nil" && kabloom("5/8") == "nil", "other text isn't a score")
check(Game.kabloom.format(6, outOf: 8) == "6/8" && Game.kabloom.format(6) == "6 right", "Kabloom score shown with its total")
let older = try! JSONDecoder().decode(GameState.Player.self, from: Data(#"{"id":"a","name":"A","score":5}"#.utf8))
check(older.outOf == nil && older.stamps == nil, "players from older versions still open")

// All-time leaderboard.
do {
    defaults.removePersistentDomain(forName: suite)
    var date = ISO8601DateFormatter().date(from: "2026-12-10T18:00:00Z")!
    func store(_ chat: String) -> ClubStore { ClubStore(chatKey: chat, defaults: defaults, now: { date }) }
    func won(_ day: String, _ who: String) -> Club.Result { .init(game: .maptap, day: day, winners: [who], players: ["Abs", "Sam"]) }
    func row(_ c: Club, _ name: String) -> [Int]? { c.allTime.first { $0.name == name }.map { [$0.wins, $0.played, $0.crowns] } }
    let x = store("x"), y = store("y")
    x.add(won("1", "Abs")); x.add(won("1", "Abs")); x.add(won("2", "Abs"))
    check(row(x.load().club, "Abs") == [2, 2, 0], "all time counts this week's games once")
    y.merge(x.load().club); y.merge(x.load().club)
    check(row(y.load().club, "Abs") == [2, 2, 0], "merging the same bubble twice changes nothing")
    y.add(won("3", "Sam"))
    date.addTimeInterval(7 * 86_400)
    check(row(x.load().club, "Abs") == [2, 2, 1] && x.load().club.standings.isEmpty, "a new week resets the week, keeps all time, adds a crown")
    x.merge(y.load().club)
    check(row(x.load().club, "Abs") == [2, 3, 1] && row(x.load().club, "Sam") == [1, 3, 0], "the copy that saw more games wins")
    x.add(won("4", "Sam"))
    check(row(x.load().club, "Sam") == [2, 4, 0], "new wins add on top")
    let newer = x.load().club
    date.addTimeInterval(-7 * 86_400)
    let z = store("z"); z.add(won("9", "Abs")); z.merge(newer)
    check(z.load().club.w == newer.w && row(z.load().club, "Abs") == [2, 4, 1], "a newer bubble catches up an older device")
    let old = try! JSONDecoder().decode(Club.self, from: Data(#"{"w":"2026-12-07","r":[]}"#.utf8))
    check(old.allTime.isEmpty, "bubbles from older versions still open")
}

// Stamps: one check per rule, each with a fresh book.
var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
var when = Date()
func at(_ s: String) { when = ISO8601DateFormatter().date(from: s)! }
func fresh() -> StampBook {
    defaults.removePersistentDomain(forName: suite)
    at("2026-12-10T12:00:00Z")
    return StampBook(defaults: defaults, calendar: utc, now: { when })
}
func game(_ g: Game, _ mine: Int, _ theirs: Int? = nil, day: String = "d", marks: String? = nil, guesses: String? = nil) -> GameState {
    var me = p("me", mine); me.marks = marks; me.guesses = guesses
    return GameState(game: g, day: day, players: [me] + (theirs.map { [p("sam", $0)] } ?? []))
}
@discardableResult func play(_ b: StampBook, _ g: GameState, chat: String = "a") -> [Stamp] {
    b.played(g, me: "me", chat: chat, finished: g.players.count > 1)
}
func days(_ b: StampBook, _ list: [Int]) { for d in list { at(String(format: "2026-12-%02dT12:00:00Z", d)); play(b, game(.maptap, 1, day: "\(d)")) } }
var b = fresh()
check(play(b, game(.maptap, 1)) == [.firstSplash] && play(b, game(.maptap, 1)).isEmpty, "First Splash, once")
check(b.saw(GameState(game: .maptap, day: "x", players: [p("sam", 950)]), me: "me", chat: "a", finished: false).isEmpty, "a friend's game earns you nothing")
check(b.tag == "1💦", "stamp tag")
b = fresh(); days(b, [1, 2]); check(b.earned[.hatTrick] == nil, "two days isn't a Hat Trick")
days(b, [4]); check(b.earned[.hatTrick] == nil, "a missed day breaks the streak")
days(b, [5, 6]); check(b.earned[.hatTrick] != nil && b.earned[.weeklyRegular] == nil, "Hat Trick")
days(b, [7, 8, 9, 10]); check(b.earned[.weeklyRegular] != nil, "Weekly Regular")
b = fresh(); check(b.wonTheWeek() == [.clubChampion], "Club Champion")
b = fresh(); play(b, game(.maptap, 1)); play(b, game(.krillion, 1)); check(b.earned[.tripleThreat] == nil, "two games isn't a Triple Threat")
check(play(b, game(.kabloom, 1)) == [.tripleThreat], "Triple Threat")
b = fresh(); play(b, game(.maptap, 899)); check(play(b, game(.maptap, 900, day: "e")) == [.globetrotter], "Globetrotter")
b = fresh(); check(play(b, game(.krillion, 1, marks: "🫧🏮🌟")) == [.firstSplash, .oneInAKrillion], "One in a Krillion")
check(play(b, game(.krillion, 1, day: "e", marks: "🏮🏮🫧🌟")) == [.deepDiver], "Deep Diver")
func kab(_ n: Int, _ of: Int?, day: String) -> GameState { var s = game(.kabloom, n, day: day); s.players[0].outOf = of; return s }
b = fresh(); play(b, kab(7, 8, day: "d")); play(b, kab(8, nil, day: "x")); check(b.earned[.cleanSweep] == nil, "7 of 8 isn't a Clean Sweep")
check(play(b, kab(8, 8, day: "e")) == [.cleanSweep], "Clean Sweep")
b = fresh(); at("2026-12-10T12:00:00Z"); play(b, game(.maptap, 1, 50)); at("2026-12-11T12:00:00Z")
check(play(b, game(.krillion, 90, 10)) == [.comebackKid], "Comeback Kid")
b = fresh(); play(b, game(.maptap, 1, 50)); at("2026-12-12T12:00:00Z"); check(play(b, game(.krillion, 90, 10)).isEmpty, "two days later isn't a comeback")
b = fresh(); for c in ["a", "b"] { play(b, game(.maptap, 1), chat: c) }; check(play(b, game(.maptap, 1), chat: "c") == [.socialButterfly], "Social Butterfly")
b = fresh(); play(b, game(.krillion, 10, guesses: "cat~10~a~b|no~0~a~b~c")); check(b.earned[.neverGaveUp] == nil, "misses don't count as never giving up")
check(play(b, game(.krillion, 10, day: "e", guesses: "cat~10~a~b~c")) == [.neverGaveUp], "Never Gave Up")
b = fresh(); at("2026-12-10T00:30:00Z"); check(play(b, game(.maptap, 1)).contains(.nightOwl), "Night Owl")
b = fresh(); at("2026-12-10T06:59:00Z"); check(play(b, game(.maptap, 1)).contains(.earlyBird), "Early Bird")
b = fresh(); at("2026-12-10T07:00:00Z"); check(play(b, game(.maptap, 1)) == [.firstSplash], "7 am is neither")
b = fresh(); check(play(b, game(.maptap, 55, 50)).contains(.photoFinish), "Photo Finish")
b = fresh(); check(!play(b, game(.maptap, 56, 50)).contains(.photoFinish) && !play(b, game(.kabloom, 6, 5)).contains(.photoFinish), "6 points, or Kabloom, isn't a Photo Finish")
b = fresh(); check(play(b, game(.maptap, 50, 50)).contains(.copycat), "Copycat")
b = fresh(); play(b, game(.maptap, 1)); check(b.saw(game(.maptap, 1, 1), me: "me", chat: "a", finished: true) == [.copycat], "opening the finished bubble counts too")
var tagged = GameState(game: .maptap, day: "d", players: [p("me", 5)]); var mine = tagged; mine.players[0].stamps = "2🎩"; mine.players[0].score = 99
tagged.merge(mine); check(tagged.players[0].stamps == "2🎩" && tagged.players[0].score == 5, "stamp tag updates without changing the score")

defaults.removePersistentDomain(forName: suite)
exit(failed == 0 ? 0 : 1)
