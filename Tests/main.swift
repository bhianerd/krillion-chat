// Run with scripts/test.sh (on the Mac, no simulator).
import Foundation
import JavaScriptCore

var failed = 0

func check(_ ok: Bool, _ what: String) { print(ok ? "ok   \(what)" : "FAIL \(what)"); if !ok { failed += 1 } }

let suite = "kc.tests"
check(!DiveHints.allowed("Sri") && !DiveHints.allowed(UUID().uuidString), "Hints ignore names and unknown installs")
let hintFixture = (1...7).map { i in
    "<h2>Prompt \(i): Name a fruit</h2>" + [30,60,85,100].map { "<tr><td>Fruit \($0)</td><td>Tier</td><td>\($0)</td></tr>" }.joined()
}.joined()
let sparse = hintFixture.components(separatedBy: "<h2>").enumerated().map { i, row in
    i < 6 ? row : "Prompt \(i): Name a fruit</h2><tr><td>Perfect</td><td>Top</td><td>100</td></tr>"
}.joined(separator: "<h2>")
let partialHints = DiveHints.parse(sparse, seed: "day")
let backupHTML = (1...7).map { "<h2 id='p\($0)'>Prompt \($0): Name a fruit</h2><li><strong>Yuzu</strong> (Rare, 60 points): citrus</li>" }.joined()
let backupHints = DiveHints.parse(backupHTML, seed: "day", alternate: true)
check(partialHints.count == 7 && partialHints.filter { !$0.picks.isEmpty }.count == 5, "Keep usable rounds when the rest only have perfect answers")
check(DiveHints.merge(partialHints, backupHints).last?.picks == ["Yuzu"], "Fill missing picks from matching prompts")
check(DiveHints.merge(partialHints, DiveHints.parse(backupHTML.replacingOccurrences(of: "fruit", with: "bird"), seed: "day", alternate: true)).last?.picks == [], "Ignore unrelated backup prompts")
let dailyMix = DiveHints.parse(hintFixture, seed: "day")
check(dailyMix.count == 7 && Set(dailyMix.map { $0.points }) == [30,60,85] && dailyMix.allSatisfy { $0.picks == ["Fruit \($0.points)"] }, "Hints rotate tiers without perfect picks")
check(DiveHints.parse(hintFixture, seed: "day").map { $0.points } == dailyMix.map { $0.points } && DiveHints.parse("", seed: "").isEmpty, "Hints are stable and reject missing pages")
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

// Dec 17: Kabloom's page jumped under the keyboard. The page now stops above it.
check(KeyboardRoom.overlap(viewHeight: 800, keyboardTop: 500, keyboardHeight: 336) == 300, "keyboard covering the bottom 300 points leaves room for it")
check(KeyboardRoom.overlap(viewHeight: 800, keyboardTop: 900, keyboardHeight: 336) == 0, "a keyboard below the app takes no room")
check(KeyboardRoom.overlap(viewHeight: 800, keyboardTop: 500, keyboardHeight: 0) == 0, "a keyboard with no height takes no room")
check(KeyboardRoom.overlap(viewHeight: 400, keyboardTop: -200, keyboardHeight: 336) == 320, "the page always keeps a sliver showing")

// Dec 11 bug: Ivan's score went in as "2026-12-11" (typed, or a share with no number) and Sri's share said "#149",
// so each phone thought it was a different game and nobody ever saw the scores.
do {
    var t = ISO8601DateFormatter().date(from: "2026-12-11T17:00:00Z")!
    let ivan = GameLog(chatKey: "split-ivan", defaults: defaults, now: { t })
    let sri = GameLog(chatKey: "split-sri", defaults: defaults, now: { t })
    let ivans = ivan.record(p("ivan", 300), game: .krillion, day: nil, opened: nil)
    check(ivans.day == "2026-12-11", "a typed Krillion score is filed under today's date")
    let opened = sri.merge(GameLink.state(from: GameLink.url(for: ivans))!)   // Sri taps Ivan's bubble
    let joined = sri.record(p("sri", 255), game: .krillion, day: "#149", opened: opened)
    check(joined.day == "#149" && joined.players.map(\.id) == ["ivan", "sri"], "sharing #149 on a bubble dated today joins that game")
    check(joined.date == "2026-12-11", "the bubble carries the puzzle's date")
    check(joined.sameGame(as: ivans), "the reply updates the same bubble instead of starting a new one")
    check(joined.waitingCount(expected: 2) == 0 && joined.winnerLine == "ivan wins Krillion #149", "both scores show and the winner is named")
    // Ivan taps Sri's bubble: his own copy (filed under the date) joins up too.
    let back = ivan.merge(GameLink.state(from: GameLink.url(for: joined))!)
    check(back.players.map(\.score) == [300, 255] && back.day == "#149", "the first player sees everyone's scores")
    check(ivan.playedToday(.krillion, by: "ivan")?.players.count == 2, "only one game is left for today")
    // Sri plays without tapping Ivan's bubble: the log still knows Ivan's game from when Sri saw it.
    let sri2 = GameLog(chatKey: "split-sri2", defaults: defaults, now: { t })
    _ = sri2.merge(ivans)
    check(sri2.record(p("sri", 255), game: .krillion, day: "#149", opened: nil).players.count == 2, "a share from the drawer joins today's game too")
    // Different puzzles still stay apart.
    var old = GameState(game: .krillion, day: "#148"); old.date = "2026-12-10"
    check(!old.sameGame(as: ivans) && !old.sameGame(as: joined), "yesterday's puzzle is a different game")
    check(!GameState(game: .kabloom, day: "2026-12-11").sameGame(as: joined), "other games stay apart")
    // Old bubbles (no date) still read.
    check(GameState(encoded: GameState(game: .krillion, day: "#149").encoded())?.date == nil, "bubbles without a date still open")
    // Kabloom the same way: a dated score, then a numbered share.
    let k1 = ivan.record(p("ivan", 6), game: .kabloom, day: nil, opened: nil)
    check(sri.record(p("sri", 7), game: .kabloom, day: "#46", opened: sri.merge(k1)).players.count == 2, "Kabloom joins the same way")
    // Three players: Ivan types (date), Sri shares (#149), then Kim joins from Sri's bubble with a typed score.
    let kim = GameLog(chatKey: "split-kim", defaults: defaults, now: { t })
    _ = kim.merge(ivans)                                    // Kim saw Ivan's dated bubble earlier
    let third = kim.record(p("kim", 280), game: .krillion, day: nil, opened: kim.merge(joined))
    check(third.day == "#149" && third.players.map(\.id) == ["ivan", "sri", "kim"], "a third player joins the joined game")
    check(third.waitingCount(expected: 3) == 0 && third.winnerLine == "ivan wins Krillion #149", "three of three played, winner named")
    check(joined.waitingCount(expected: 3) == 1, "with two of three in, it still waits for the third")
    // Each of the first two sees all three once they tap Kim's bubble.
    let link = GameLink.state(from: GameLink.url(for: third))!
    check(ivan.merge(link).players.count == 3 && sri.merge(link).players.count == 3, "everyone sees all three scores")
    // Kim shares #149 from the drawer having only seen Ivan's dated bubble: still one game of three after Sri's lands.
    let kim2 = GameLog(chatKey: "split-kim2", defaults: defaults, now: { t })
    _ = kim2.merge(ivans)
    _ = kim2.record(p("kim", 280), game: .krillion, day: "#149", opened: nil)
    check(kim2.merge(GameLink.state(from: GameLink.url(for: joined))!).players.map(\.id).sorted() == ["ivan", "kim", "sri"], "three bubbles from three phones fold into one game")

    // Krillion's day is New York's: 11:30 pm in Los Angeles is already the next puzzle.
    t = ISO8601DateFormatter().date(from: "2026-12-12T07:30:00Z")!
    check(Game.krillion.todayKey(t) == "2026-12-12", "a typed Krillion score uses New York's date")
}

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
// Dec 16: Kabloom's new text share, with 🔥 for an answer that burned one a later question needed.
check(kabloom("Kabloom #52 🌋 7/8\n🟩🟩🟩🟩🟩🟩🔥💥\nBurned my answer at Q7. Needed it at Q8.\nBeat my climb 👉 https://kabloom.io/#beat=52-7") == "#52 7/8 🟩🟩🟩🟩🟩🟩🔥💥", "Kabloom's text share with a burned answer")
check(kabloom("Kabloom #52 🌋\n🟩🔥🟩💥") == "#52 3/4 🟩🔥🟩💥", "a burned answer still counts as right")
// Kabloom guesses: what you said and how many others said it; -1 is where the climb ended.
let kg = Guesses.decode("Ring~12667|Star~-1|—~-1")
check(kg.map { Guesses.label($0, game: .kabloom) } == ["Ring, 12,667 others said it", "Star, out", "time ran out"], "Kabloom guesses read out")
// Dec 26: perfect climbs give a share of players instead of a count.
let kp = Guesses.decode("Tuvalu~5%|Russia~<1%|Taiwan")
check(kp.map { Guesses.label($0, game: .kabloom) } == ["Tuvalu · 5%", "Russia · <1%", "Taiwan"] && kp.allSatisfy { $0.km == nil }, "Kabloom's shares of players read out")
check(Guesses.short(12667) == "12.7k" && Guesses.short(940) == "940" && Guesses.short(8000) == "8k", "short counts for the chips")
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
    x.rememberPlayer("Abs")
    y.rememberPlayer("Sam")
    let joint = store("joint")
    joint.rememberPlayer("Sam")
    joint.add(won("1","Abs")); joint.add(won("2","Sam"))
    x.add(won("1", "Abs")); x.add(won("1", "Abs")); x.add(won("2", "Abs"))
    check(row(x.load().club, "Abs") == [2, 2, 0], "all time counts this week's games once")
    y.merge(x.load().club); y.merge(x.load().club)
    check(row(y.load().club, "Abs") == [2, 2, 0], "merging the same bubble twice changes nothing")
    y.add(won("3", "Sam"))
    date.addTimeInterval(7 * 86_400)
    check(row(x.load().club, "Abs") == [2, 2, 1] && x.load().club.standings.isEmpty, "a new week resets the week, keeps all time, adds a crown")
    _ = joint.load()
    x.merge(y.load().club)
    check(WeeklyPrizes(chat:"joint",defaults:defaults).receipts.count == 1, "a co-champion gets one pull")
    check(WeeklyPrizes(chat:"x",defaults:defaults).receipts.count == 1 && WeeklyPrizes(chat:"y",defaults:defaults).receipts.isEmpty, "only the winning player gets a pull")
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

// Krillion clears its saved game when a dive ends and keeps the answers in its stats.
js.evaluateScript("""
localStorage = mk(); sessionStorage = mk(); kcTried = {};
localStorage.setItem('krillion:account:u1:krillion:stats:v1', JSON.stringify({gamesPlayed:2,history:{
 '2026-12-08':{score:10,tiers:['plankton'],results:[{promptId:'x',rawAnswer:'old',answer:'old',tier:'plankton',score:10}]},
 '2026-12-09':{score:40,tiers:['plankton','miss','rare'],results:[
  {promptId:'a',rawAnswer:'nyc',answer:'new york city',displayAnswer:'New York City',tier:'plankton',score:10},
  {promptId:'b',rawAnswer:null,answer:null,tier:null,score:0},
  {promptId:'c',rawAnswer:'Oslo',answer:'oslo',tier:'rare',score:30}]},
 '2026-12-07':{score:5}}}));
""")
check(js.evaluateScript("krillionAnswers()").toString() == "nyc~10|—~0|Oslo~30", "Krillion answers after the dive has ended")
js.evaluateScript("localStorage.setItem('krillion:game:v1', JSON.stringify({date:'2026-12-08',results:[{promptId:'x',rawAnswer:'half',score:10}]}));")
check(js.evaluateScript("krillionAnswers()").toString() == "nyc~10|—~0|Oslo~30", "an older unfinished dive doesn't win")
let guessLog = GameLog(chatKey: "g", defaults: defaults, now: { clock })
_ = guessLog.record(p("me", 255), game: .krillion, day: "#150", opened: nil)
var again = p("me", 255); again.guesses = "nyc~10"
check(guessLog.record(again, game: .krillion, day: "#150", opened: nil).players.first?.guesses == "nyc~10", "sharing again adds missing guesses")
again.score = 300; again.guesses = "cat~30"
check(guessLog.record(again, game: .krillion, day: "#150", opened: nil).players.first?.guesses == "nyc~10", "a different score doesn't change them")

// The guessing games' share text, as their sites build it.
func shared(_ g: Game, _ s: String) -> String { g.parse(s).map { "\($0.day ?? "-") \($0.score) \($0.marks ?? "-")" } ?? "nil" }
let globleText = "Globle Stats\n🌎 Dec 10, 2026 🌍\n🔥 3 | Avg. Guesses: 7.5\n🟨🟧🟥🟩 = 4\n\nhttps://globle-game.com\n#globle"
check(shared(.globle, globleText) == "2026-12-10 4 🟨🟧🟥🟩", "Globle share")
check(shared(.globle, globleText.replacingOccurrences(of: "🟨🟧🟥🟩 = 4", with: "🟨🟨🟨🟨🟨🟨🟨🟨\n🟧🟧🟧🟩 = 12")) == "2026-12-10 12 🟨🟨🟨🟨🟨🟨🟧🟧🟧🟩", "a long Globle keeps its last ten")
check(shared(.globle, globleText.replacingOccurrences(of: "🟨🟧🟥🟩 = 4", with: "-- = --")) == "nil", "unfinished Globle isn't a score")
check(shared(.framed, "Framed #1735\n🎥 🟥 🟥 🟩 ⬛ ⬛ ⬛\n\nhttps://framed.wtf") == "#1735 3 🟥🟥🟩⬛⬛⬛", "Framed share")
check(shared(.framed, "Framed #1735\n🎥 🟥 🟥 🟥 🟥 🟥 🟥\n\nhttps://framed.wtf") == "#1735 7 🟥🟥🟥🟥🟥🟥", "Framed miss")
check(shared(.framed, "Framed - One Frame Challenge #600\n🎥 🟩 ⬛ ⬛ ⬛ ⬛ ⬛\n\nhttps://framed.wtf/one-frame") == "nil", "Framed's other games don't count")
let contextoText = "I played contexto.me 12/10/2026 and got it in 45 guesses and 2 hints.\n\n🟩🟩 5\n🟨🟨🟨 8\n🟥🟥🟥🟥 32"
check(shared(.contexto, contextoText) == "2026-12-10 45 🟩🟨🟥" && Game.contexto.parse(contextoText)?.rounds == [5, 8, 32], "Contexto share")
check(shared(.contexto, "I played contexto.me 12/10/2026 but I gave up in 60 guesses.\n\n 0\n🟨 8\n🟥🟥 52") == "2026-12-10 1060 🟩🟨🟥", "Contexto give-up")
check(shared(.contexto, "I played contexto.me Unlimited and got it in 45 guesses.") == "nil", "Contexto Unlimited doesn't count")
check(GameState(game: .globle, day: "d", players: [p("a", 9), p("b", 4)]).winners.map(\.id) == ["b"], "fewer guesses wins")
check(GameState(game: .framed, day: "d", players: [p("a", 7), p("b", 7)]).winners.isEmpty, "nobody wins if everyone misses")
check(GameState(game: .contexto, day: "d", players: [p("a", 1005), p("b", 300)]).ranked.map(\.id) == ["b", "a"], "giving up ranks last")
check(Game.framed.format(3) == "3 of 6" && Game.framed.format(7) == "missed" && Game.contexto.format(1060) == "gave up" && Game.globle.format(1) == "1 guess", "guess scores as shown")
let kept = GameState(game: .contexto, day: "2026-12-10", players: [p("a", 45)])
check(GameLink.state(from: GameLink.url(for: kept)) == kept, "a new game's bubble opens again")
js.evaluateScript(GuessScript.source)
// Kabloom's saved climb (copied from a real 8/8 on Dec 29), for when its results page can't be read.
do {
    let kb = JSContext()!
    kb.evaluateScript("""
    function clip(v) { return String(v == null ? '' : v).replace(/[|~]/g, ' ').trim().slice(0, 18); }
    var saved = {}, localStorage = { get length() { return Object.keys(saved).length; }, key: function (i) { return Object.keys(saved)[i]; }, getItem: function (k) { return k in saved ? saved[k] : null; } };
    var rows = [], document = { title: 'Kabloom #65', querySelectorAll: function () { return rows; } };
    function row(cls, parts) { return { className: cls, querySelector: function (q) { return q in parts ? { textContent: parts[q] } : null; } }; }
    """ + GuessScript.source)
    func read(_ setup: String) -> String { kb.evaluateScript(setup + "; savedGuesses('kabloom.io')")?.toString() ?? "nil" }
    check(read("rows = [row('ok', { '.ap-row > span': 'Myanmar', '.ap-row > em': '2%' }), row('ok', { '.ap-row > span': 'Tuvalu', '.ap-row > em': '5%' })]") == "Myanmar~2%|Tuvalu~5%", "Kabloom's perfect-climb page gives the answers")
    check(read("rows = [row('ok', { '.ap-row > span': 'Myanmar' }), row('out', { '.ap-row > span': 'Tuvalu', '.ap-row > em': '5%' }), row('out', { '.ap-row > span': 'Time ran out' })]") == "Myanmar|Tuvalu~-1|—~-1", "that page's misses and missing shares")
    check(read("rows = [row('ok', {})]; saved = { 'kb:run:64': JSON.stringify({ n: 64, phase: 'done', answers: ['m:1'], right: [true], said: { 'm:1': 'Rocky' } }), 'kb:run:65': JSON.stringify({ n: 65, phase: 'done', answers: ['country:MMR', 'country:TUV', null], right: [true, false, false], said: { 'country:MMR': 'Myanmar', 'country:TUV': 'Tuvalu' } }) }") == "Myanmar|Tuvalu~-1|—~-1", "an unknown Kabloom page falls back to that day's saved climb")
    check(read("document.title = 'Kabloom'; delete saved['kb:run:65']") == "Rocky", "with no day on screen, the newest saved climb")
    check(read("saved = {}") == "", "nothing to read is no guesses, not a crash")
}
js.evaluateScript("""
localStorage = mk();
localStorage.setItem('guesses', JSON.stringify({day:'2026-12-10',countries:['Brazil','Spain','Morocco']}));
localStorage.setItem('gameData', JSON.stringify({gameState:'won',currentGuess:2,guesses:['Jaws','','The Truman Show','','','']}));
localStorage.setItem('contexto-games-en', JSON.stringify({1:{guessHistory:[{word:'old',distance:0}]},1500:{guessHistory:[{word:'boat',distance:310},{word:'river',distance:0},{word:'lake',distance:3}]}}));
""")
check(js.evaluateScript("savedGuesses('globle-game.com')").toString() == "Brazil|Spain|Morocco", "Globle guesses")
check(js.evaluateScript("savedGuesses('framed.wtf')").toString() == "Jaws|—|The Truman Show", "Framed guesses")
check(js.evaluateScript("savedGuesses('contexto.me')").toString() == "river~0|lake~3|boat~310", "Contexto guesses, closest first")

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
check(play(b, game(.maptap, 1)).isEmpty && Set(b.earned.keys) == [.whimsy, .avocado] && b.tag == nil, "only the starters at first")
check(play(b, game(.maptap, 900, day: "e")) == [.onFleek] && play(b, game(.maptap, 900, day: "e")).isEmpty, "a stamp is earned once")
check(b.tag == "3💅", "stamp tag")
check(b.saw(GameState(game: .maptap, day: "x", players: [p("sam", 0)]), me: "me", chat: "a", finished: false).isEmpty, "a friend's game earns you nothing")
check(Stamp.Edition.allCases.map { $0.stamps.count } == [2, 9, 9, 9, 6, 6, 6], "2 starters, 9 in the first three editions, 6 in the rest")
check(Stamp.allCases.allSatisfy { FileManager.default.fileExists(atPath: "MessagesExtension/Stickers/\($0.rawValue).png") }, "every stamp has its sticker")
b = fresh(); check(!play(b, game(.maptap, 899)).contains(.onFleek), "899 isn't On fleek")
b = fresh(); check(play(b, game(.maptap, 10, 50)) == [.cooked], "I'm cooked")
b = fresh(); check(play(b, game(.maptap, 50, 50)).isEmpty, "a tie isn't last")
b = fresh(); var three = game(.maptap, 30, 50); three.players.append(p("kim", 10)); check(play(b, three).isEmpty, "second of three isn't last")
check(b.played(game(.maptap, 1, 50, day: "e"), me: "me", chat: "a", finished: false).isEmpty, "nobody is last until everyone has played")
b = fresh(); check(b.wonTheWeek() == [.mogged], "Mogged")
b = fresh(); check(play(b, game(.krillion, 10, guesses: "cat~10~a~b|cow~0~a")).isEmpty, "two wrong tries isn't a crash out or YOLO")
check(play(b, game(.krillion, 10, day: "e", guesses: "cow~0~a~b")) == [.crashedOut] , "Crashed out")
check(play(b, game(.krillion, 10, day: "f", guesses: "cat~10~a~b~c")) == [.yolo], "YOLO")
b = fresh(); check(play(b, game(.maptap, 55, 50)) == [.cortisol], "Cortisol spike")
b = fresh(); check(play(b, game(.maptap, 56, 50)).isEmpty && play(b, game(.kabloom, 6, 5)).isEmpty, "6 points, or Kabloom, isn't a Cortisol spike")
b = fresh(); days(b, [1, 2, 3, 4, 5, 6]); check(b.earned[.lockedIn] == nil, "six days isn't Locked in")
days(b, [7]); check(b.earned[.lockedIn] != nil, "Locked in")
b = fresh(); days(b, [1, 4]); check(b.earned[.bedRotting] == nil, "skipping two days isn't Bed rotting")
days(b, [8]); check(b.earned[.bedRotting] != nil, "Bed rotting")
func kab(_ n: Int, _ of: Int?, day: String) -> GameState { var s = game(.kabloom, n, day: day); s.players[0].outOf = of; return s }
b = fresh(); play(b, kab(7, 8, day: "d")); play(b, kab(8, nil, day: "x")); play(b, game(.maptap, 999)); check(b.earned[.noCap] == nil, "nearly perfect isn't No cap")
check(play(b, kab(8, 8, day: "e")) == [.noCap], "No cap in Kabloom")
b = fresh(); check(play(b, game(.maptap, 1000)).contains(.noCap), "No cap in MapTap")
func results(_ b: StampBook, _ list: [(Int, Bool)]) { for (d, won) in list { at(String(format: "2026-12-%02dT12:00:00Z", d)); play(b, game(.maptap, won ? 90 : 10, 50, day: "\(d)")) } }
b = fresh(); results(b, [(1, true), (2, true), (3, false), (4, true)]); check(b.earned[.glazing] == nil, "a loss breaks the wins")
results(b, [(5, true), (6, true)]); check(b.earned[.glazing] != nil, "Stop glazing")
b = fresh(); days(b, [8, 9, 10, 11]); check(b.earned[.adulting] == nil, "Tuesday to Friday isn't Adulting")
days(b, [14, 15, 16, 17]); check(b.earned[.adulting] == nil, "Monday to Thursday isn't Adulting")
days(b, [18]); check(b.earned[.adulting] != nil, "Adulting is hard")
b = fresh(); check(play(b, game(.kabloom, 0)) == [.cantEven], "I can't even")
b = fresh(); at("2026-12-10T00:30:00Z"); check(play(b, game(.maptap, 1)) == [.rawr], "Rawr XD")
b = fresh(); at("2026-12-10T06:59:00Z"); check(play(b, game(.maptap, 1)) == [.unc], "Unc behavior")
b = fresh(); at("2026-12-10T07:00:00Z"); play(b, game(.maptap, 1)); at("2026-12-11T01:00:00Z"); check(play(b, game(.maptap, 1)).isEmpty, "7 am is neither, and sending again later doesn't count")
b = fresh(); play(b, game(.maptap, 1)); play(b, game(.krillion, 1)); check(b.earned[.pumpkin] == nil, "two games isn't enough")
check(play(b, game(.kabloom, 1)) == [.pumpkin], "Pumpkin spice everything")
b = fresh(); play(b, game(.globle, 3)); play(b, game(.framed, 3)); check(play(b, game(.contexto, 30)) == [.pumpkin], "any three games count")
b = fresh(); check(play(b, game(.globle, 1)) == [.noCap, .totallyRad, .latchkey] && play(b, game(.framed, 7)) == [.cantEven, .backInMyDay], "first try and a miss")
b = fresh(); check(play(b, game(.globle, 9, 4)) == [.cooked, .whatever] && play(b, game(.contexto, 20, 24)) == [.brb], "more guesses comes last; a close Contexto isn't a Cortisol spike")
b = fresh(); check(play(b, game(.framed, 7, 7)) == [.cantEven, .backInMyDay], "everyone missing isn't coming last")
b = fresh(); check(b.daysPlayed == 0, "no days yet"); play(b, game(.maptap, 1)); play(b, game(.krillion, 1)); play(b, game(.kabloom, 1)); check(b.daysPlayed == 1, "three games in a day is one day")
at("2026-12-20T12:00:00Z"); play(b, game(.maptap, 1)); check(b.daysPlayed == 1, "sending an old game again isn't a new day")
play(b, game(.maptap, 1, day: "e")); check(b.daysPlayed == 2, "days don't have to be in a row")
b = fresh(); check(!b.tryReviewCode("Doodle") && b.unlockDays == 0, "a name isn't the review code")
check(b.tryReviewCode(" doodlereview26 ") && Game.allCases.allSatisfy { b.unlockDays >= $0.unlockDays } && b.daysPlayed == 0, "the review code opens every game")
check(fresh().unlockDays == 0, "games start locked")
check(Game.allCases.map(\.unlockDays) == [0, 0, 0, 7, 14, 21, 28, 0], "games unlock in order, Pop Quiz first; Dles from the start")
b = fresh(); check(play(b, game(.krillion, 1, marks: "🫧🏮🌟")) == [.ermahgerd], "Ermahgerd")
b = fresh(); var squad = game(.maptap, 60, 70); squad.players += [p("kim", 1)]; check(play(b, squad).isEmpty, "three isn't a squad")
squad.players += [p("lee", 2)]; check(b.saw(squad, me: "me", chat: "a", finished: true) == [.squadGoals], "Squad goals, when a friend joins later")
b = fresh(); results(b, [(1, false), (2, false), (3, false)]); check(b.earned[.keepCalm] == nil, "three losses aren't enough on their own")
at("2026-12-03T13:00:00Z"); play(b, game(.maptap, 10, 50, day: "3")); check(b.earned[.keepCalm] == nil, "sending the third loss again isn't playing on")
results(b, [(4, true)]); check(b.earned[.keepCalm] != nil, "Keep calm and play on")
b = fresh(); defaults.set(Data(#"{"earned":{"nightOwl":5,"firstSplash":1},"order":["firstSplash","nightOwl"],"plays":[]}"#.utf8), forKey: "stamps.v1")
check(Set(b.earned.keys) == [.whimsy, .avocado, .rawr] && b.tag == "3🖤", "version 1.2's matching stamps carry over")
var tagged = GameState(game: .maptap, day: "d", players: [p("me", 5)]); var mine = tagged; mine.players[0].stamps = "2🎩"; mine.players[0].score = 99
tagged.merge(mine); check(tagged.players[0].stamps == "2🎩" && tagged.players[0].score == 5, "stamp tag updates without changing the score")

// Pop Quiz: same quiz for everyone on a day, sane problems every day of the year.
check(QuizSubject.of(day: "2026-12-14") == .math && QuizSubject.of(day: "2026-12-15") == .words && QuizSubject.of(day: "2026-12-17") == .geography
      && QuizSubject.of(day: "2026-12-19") == .elective && QuizSubject.of(day: "2026-12-13") == .elective, "one subject a day, Monday is math, weekends are extra subjects")
check(["2026-12-19", "2026-12-20", "2026-12-26", "2026-12-27", "2027-01-23"].map { Elective.of(day: $0) } == [.history, .health, .art, .computers, .history]
      && Elective.of(day: "2026-12-18") == nil, "two extra subjects a weekend, all ten every 5 weeks")
check(PopQuiz(day: "2026-12-19").dayName == "History Saturday" && PopQuiz(day: "2026-12-20").dayName == "Health Science Sunday"
      && PopQuiz(day: "2026-12-15").dayName == "Words & Grammar Tuesday", "day names")
check(PopQuiz(day: "2026-12-20").problems.allSatisfy { ["Health Science", "PhD Bonus"].contains($0.format) }, "Health Science Sunday is all health science")
let tuesdays = (0..<6).flatMap { PopQuiz(day: PopQuiz.dayFormatter.string(from: ISO8601DateFormatter().date(from: "2026-12-15T12:00:00Z")!.addingTimeInterval(Double($0) * 7 * 86_400))).problems.map(\.format) }
check(tuesdays.contains("Fix It") && tuesdays.contains("Spelling Bee"), "Tuesday mixes words and grammar")

// No repeats: a list is used up before anything in it comes back.
var deck = QuizDeck()
let dealt = (0..<20).map { _ -> Int in let x = deck.deal(Array(0..<10), "t"); deck.keep(); return x }
check(Set(dealt.prefix(10)).count == 10 && Set(dealt.suffix(10)).count == 10, "a deck deals every question once per round")
var undo = QuizDeck(); _ = undo.deal(Array(0..<10), "t"); undo.drop()
var newDeck = QuizDeck()
check(undo.deal(Array(0..<10), "t") == newDeck.deal(Array(0..<10), "t"), "a question that didn't make the quiz goes back on the deck")

// Every hand-written question is fair: three different wrong answers, none of them the right one.
var unfair: [String] = []
var facts: [QuizFact] = QuizMaker.riddles + QuizMaker.rhymes + QuizMaker.meanings
facts += QuizMaker.opposites.flatMap { $0 }
facts += QuizMaker.plurals.flatMap { $0 }
facts += QuizMaker.grammarPhD + QuizMaker.sciencePhD
facts += QuizMaker.facts.flatMap { $0 }
facts += QuizMaker.mapSkills + QuizMaker.geographyPhD
for tiers in QuizMaker.electives.values { facts += tiers.flatMap { $0 } }
for f in facts where Set(f.2).count < 3 || f.2.contains(f.1) { unfair.append(f.0) }
for (sentence, wrong) in QuizMaker.fixIts.flatMap({ $0 }) where QuizMaker.fixItIndex(sentence.split(separator: " ").map(String.init), wrong) == nil { unfair.append(sentence) }
check(unfair.isEmpty, "hand-written questions are fair" + (unfair.isEmpty ? "" : ": " + unfair.prefix(5).joined(separator: "; ")))
check(Elective.allCases.allSatisfy { e in QuizMaker.electives[e]?.count == 3 && QuizMaker.electives[e]!.allSatisfy { $0.count >= 10 } }, "every extra subject has 10+ questions at each level")
check(PopQuiz(day: "2026-12-14").problems == PopQuiz(day: "2026-12-14").problems, "same day, same quiz")
check(PopQuiz(day: "2026-12-14").problems != PopQuiz(day: "2026-12-21").problems, "next Monday is a different quiz")
var bad: [String] = []
var streams: [String: [String]] = [:]
var dayDate = ISO8601DateFormatter().date(from: "2026-12-01T12:00:00Z")!
for _ in 0..<400 {
    let day = PopQuiz.dayFormatter.string(from: dayDate)
    dayDate = dayDate.addingTimeInterval(86_400)
    let q = PopQuiz(day: day)
    if q.levels.map(\.problems.count) != [3, 3, 3, 3, 3, 1] { bad.append("\(day) counts \(q.levels.map(\.problems.count))") }
    for (level, problems) in q.levels {
        // Only the hand-written ones: made-up problems can come back by chance.
        for p in problems where !["Line Up", "Unscramble", "Higher or Lower", "What Comes Next", "Odd One Out"].contains(p.format) && !p.format.hasPrefix("Say It") {
            guard case .pick(let options, _) = p.kind else { continue }
            // A weekend subject's levels share a list: easy (K, Elementary), medium (Middle, High), hard (College, PhD).
            let stream = q.elective.map { "\($0.name)|\(level == .phd ? 2 : level.rawValue / 2)" } ?? "\(p.format)|\(level)"
            streams[stream, default: []].append(p.format == "Fix It" ? options.joined(separator: " ") : p.prompt + "=" + p.answerText)
        }
    }
    for p in q.problems {
        switch p.kind {
        case .pick(let o, let a):
            if !(0..<o.count).contains(a) || o.count < 2 { bad.append("\(day) pick \(p.prompt)") }
            if p.format != "Fix It", Set(o).count != o.count { bad.append("\(day) repeated option \(p.prompt) \(o)") }
        case .pop(let items, let c):
            if items.count != 6 || c.isEmpty || c.count == items.count || Set(items).count != 6 { bad.append("\(day) pop \(p.prompt) \(items)") }
        case .order(let items):
            if items.count < 3 { bad.append("\(day) order \(p.prompt)") }
        case .number(let n):
            if abs(n) > 9_999_999 { bad.append("\(day) number \(p.prompt)") }
        }
    }
}
check(bad.isEmpty, "400 days of quizzes are well formed" + (bad.isEmpty ? "" : ": " + bad.prefix(5).joined(separator: "; ")))
let repeats = streams.filter { Set($0.value.prefix(8)).count < min(8, $0.value.count) }.keys.sorted()
check(repeats.isEmpty, "hand-written questions don't come back early" + (repeats.isEmpty ? "" : ": " + repeats.prefix(5).joined(separator: "; ")))

// Saved progress: reopening today's quiz picks up the save; another day or player doesn't.
let quizDefaults = UserDefaults(suiteName: "kc.tests.quiz")!
quizDefaults.removePersistentDomain(forName: "kc.tests.quiz")
let save = QuizSave(day: "2026-12-17", answers: [[QuizAnswer(given: "7", right: true, seconds: 2)], [], [], [], [], []],
                    extraCredit: [true, false, false, false, false, false], hallPassUsed: false, levelIndex: 0, done: false)
save.store(player: "me", defaults: quizDefaults)
check(QuizSave.load(day: "2026-12-17", player: "me", defaults: quizDefaults) == save, "today's quiz is saved")
check(QuizSave.load(day: "2026-12-18", player: "me", defaults: quizDefaults) == nil && QuizSave.load(day: "2026-12-17", player: "sam", defaults: quizDefaults) == nil,
      "a new day or another player starts fresh")

// One save for every chat: older builds filed it under each chat's own id. Those fold into the phone's own
// save once (the furthest along wins, histories merge), and debug seats are left alone.
let chatDefaults = UserDefaults(suiteName: "kc.tests.quizchats")!
chatDefaults.removePersistentDomain(forName: "kc.tests.quizchats")
let finishedInA = QuizSave(day: "2026-12-17", answers: Array(repeating: [QuizAnswer(given: "7", right: true, seconds: 2)], count: 6),
                           extraCredit: Array(repeating: false, count: 6), hallPassUsed: false, levelIndex: 5, done: true)
let startedInB = QuizSave(day: "2026-12-17", answers: [[QuizAnswer(given: "7", right: true, seconds: 2)], [], [], [], [], []],
                          extraCredit: Array(repeating: false, count: 6), hallPassUsed: false, levelIndex: 0, done: false)
let yesterdayInC = QuizSave(day: "2026-12-16", answers: finishedInA.answers, extraCredit: finishedInA.extraCredit, hallPassUsed: false, levelIndex: 5, done: true)
finishedInA.store(player: "A1B2-chatA", defaults: chatDefaults)
startedInB.store(player: "C3D4-chatB", defaults: chatDefaults)
yesterdayInC.store(player: "E5F6-chatC", defaults: chatDefaults)
QuizHistory.record(day: "2026-12-17", marks: "AAAAA★", player: "A1B2-chatA", defaults: chatDefaults)
QuizHistory.record(day: "2026-12-15", marks: "AABBA·", player: "C3D4-chatB", defaults: chatDefaults)
QuizHistory.record(day: "2026-12-16", marks: "FFFFF·", player: "seat-sam", defaults: chatDefaults)
QuizSave.adoptPerChatSaves(defaults: chatDefaults, skip: ["seat-sam"])
check(QuizSave.load(day: "2026-12-17", player: QuizSave.owner, defaults: chatDefaults) == finishedInA,
      "a quiz finished in one chat is the save every chat opens (the furthest along wins)")
check(QuizHistory.load(player: QuizSave.owner, defaults: chatDefaults) == ["2026-12-17": "AAAAA★", "2026-12-15": "AABBA·"],
      "report card history from every chat is kept, not a debug seat's")
startedInB.store(player: QuizSave.owner, defaults: chatDefaults)
QuizSave.adoptPerChatSaves(defaults: chatDefaults)
check(QuizSave.load(day: "2026-12-17", player: QuizSave.owner, defaults: chatDefaults) == startedInB, "old saves are only folded in once")
check(finishedInA.isFurther(than: startedInB) && !startedInB.isFurther(than: finishedInA) && finishedInA.isFurther(than: yesterdayInC), "further along: later day, then finished, then more answers")
QuizHistory.record(day: "2026-12-13", marks: "AAAAA★", player: QuizSave.owner, defaults: chatDefaults)
check(QuizHistory.week(of: "2026-12-17", player: QuizSave.owner, defaults: chatDefaults) == ["2026-12-17": "AAAAA★", "2026-12-15": "AABBA·"],
      "this week's report cards go to the chat's GPA board (not last week's)")
var otherChat = Club(w: "2026-12-14")
for (day, marks) in QuizHistory.week(of: "2026-12-17", player: QuizSave.owner, defaults: chatDefaults) { otherChat.addGrades(day: day, ["Abs": marks]) }
check(otherChat.gpaStandings(today: "2026-12-17").first.map { $0.name == "Abs" && $0.present == 2 && $0.absent == 1 } == true,
      "handing in to another chat puts your week on its GPA board")

// Grades: weighted percent → letter with + and −, on a 4.0 scale.
check(QuizGrade.percent("AAAAA★") == 100 && QuizGrade.letter(100) == "A+" && QuizGrade.points(100) == 4.0, "straight A's are an A+")
check(QuizGrade.percent("AABBA·").map { abs($0 - 85.56) < 0.01 } == true && QuizGrade.letter(85.56) == "B" && QuizGrade.points(85.56) == 3.0, "weighted percent and letter")
check(QuizGrade.percent("FAAAA·")! > QuizGrade.percent("AAAAF·")!, "harder classes count for more")
check(abs(QuizGrade.percent("AABBA★")! - QuizGrade.percent("AABBA·")! - 2) < 0.001 && QuizGrade.percent("FFFFF·") == 0 && QuizGrade.percent("🟩🟩") == nil, "PhD bonus adds 2 points; other games' marks aren't grades")
check(QuizGrade.letter(gpa: 3.9) == "A" && QuizGrade.letter(gpa: 3.6) == "A−" && QuizGrade.letter(gpa: 0.2) == "F" && QuizGrade.format(3.333) == "3.33", "GPA letters")
check(QuizGrade.days(around: "2026-12-17", length: 7) == ["2026-12-14", "2026-12-15", "2026-12-16", "2026-12-17", "2026-12-18", "2026-12-19", "2026-12-20"], "weeks start Monday")
check(QuizGrade.period(of: "2026-11-30") == 1 && QuizGrade.period(of: "2027-01-10") == 1 && QuizGrade.period(of: "2027-01-11") == 2
      && QuizGrade.days(around: "2026-12-17", length: 42).count == 42, "6-week grading periods")
let term = QuizGrade.Term(days: QuizGrade.days(around: "2026-12-17", length: 7), grades: ["2026-12-14": "AAAAA★", "2026-12-16": "AABBA·", "2026-12-13": "AAAAA★"], today: "2026-12-17")
check(term.gpa.map { abs($0 - 7.0 / 3) < 0.001 } == true && term.present == 2 && term.absent == 1, "weekly GPA: a missed day is an F, today doesn't count yet")
check(term.bySubject.first?.subject == "Math" && term.bySubject.last?.subject == "Words & Grammar", "best subject first")
QuizHistory.record(day: "2026-12-17", marks: "ABCFA★", player: "me", defaults: quizDefaults)
check(QuizHistory.load(player: "me", defaults: quizDefaults) == ["2026-12-17": "ABCFA★"] && QuizHistory.load(player: "sam", defaults: quizDefaults).isEmpty, "finished quizzes are kept for the report cards")

// Weekly GPA board for the chat, carried in the club like the wins.
var gpaClub = Club(w: "2026-12-14")
gpaClub.addGrades(day: "2026-12-14", ["Sam": "AAAAA★", "Abs": "AABBA·", "Cy": "🟩"])
var theirClub = Club(w: "2026-12-14")
theirClub.addGrades(day: "2026-12-15", ["Abs": "AAAAA★"])
theirClub.addGrades(day: "2026-12-14", ["Sam": "AAAAA★"])
gpaClub.merge(theirClub)
let board = gpaClub.gpaStandings(today: "2026-12-16")
check(board.map(\.name) == ["Abs", "Sam"] && board[0].gpa == 3.5 && board[1].gpa == 2.0 && board[1].absent == 1, "GPA board ranks by GPA; a missed day counts as an F")
check(gpaClub.gpaStandings(today: "2026-12-15").map(\.name) == ["Sam", "Abs"], "today's quiz isn't an absence yet")
let roundTrip = try! JSONDecoder().decode(Club.self, from: JSONEncoder().encode(gpaClub))
check(roundTrip.quizGrades == gpaClub.quizGrades && (try? JSONDecoder().decode(Club.self, from: Data(#"{"w":"2026-12-14","r":[]}"#.utf8)))?.q == nil, "grades ride in the bubble; old bubbles have none")
func qa(_ right: Bool, _ s: Double = 2, pass: Bool = false) -> QuizAnswer { QuizAnswer(given: right ? "7" : "Pluto", right: right, seconds: s, hallPass: pass) }
check(QuizScore.points(level: .kindergarten, seconds: 2) == 150 && QuizScore.points(level: .college, seconds: 30) == 500, "speed bonus up to +50%")
check(QuizScore.levelPoints(.elementary, [qa(true), qa(true), qa(false)], extraCredit: true) == 0, "extra credit miss is detention")
check(QuizScore.levelPoints(.elementary, [qa(true), qa(true), qa(false, pass: true)], extraCredit: true) == 1200, "a hall pass isn't detention")
check(QuizScore.levelPoints(.elementary, [qa(true), qa(true), qa(false)], extraCredit: false) == 600, "playing it safe keeps the rights")
let card = [[qa(true), qa(true), qa(true)], [qa(true), qa(true), qa(false)], [qa(true), qa(false), qa(false)], [qa(false), qa(false), qa(false)], [qa(true), qa(true), qa(true)], [qa(true)]]
check(QuizScore.marks(card) == "ABCFA★", "report card letters")
let qg = QuizScore.guesses(card) ?? ""
check(qg.hasPrefix("7~1|7~1|7~1|7~1") && Guesses.decode(qg).count == 16, "answers ride along for the reveal")
var ann = p("Ann", 10); ann.guesses = qg; var bo = p("Bo", 9); bo.guesses = qg; var cy = p("Cy", 8); cy.guesses = "7~1"
let minds = QuizScore.greatMinds([ann, bo, cy])
check(minds.first.map { $0.0 == 6 && $0.1 == "Pluto" && $0.2 == ["Ann", "Bo"] } == true, "great minds, wrong answer")
check(Game.popquiz.format(1234) == "1,234 pts" && !Game.popquiz.isOwn(URL(string: "https://example.com")!), "Pop Quiz scores and no website")

// 1.6 stamps: Gen Alpha (Pop Quiz), Gen X (Globle), Boomer (Framed), Old Internet (Contexto).
b = fresh(); check(play(b, game(.popquiz, 4567, marks: "ABBAC·")) == [.sixSeven], "Six seven")
b = fresh(); check(play(b, game(.popquiz, 4000, marks: "AAABA★")) == [.aura], "+1000 aura")
b = fresh(); check(play(b, game(.popquiz, 4000, marks: "FAABA★")) == [.aura, .isThisReal, .brainrot], "Chat, is this real? (and Brainrot)")
b = fresh(); check(play(b, game(.popquiz, 4000, marks: "BCBCB·")) == [.mid] && play(b, game(.popquiz, 4000, day: "e", marks: "BCBCA·")).isEmpty, "Mid, and an A isn't mid")
b = fresh(); check(play(b, game(.popquiz, 4000, marks: "AAAAA★")) == [.noCap, .aura], "straight A's")
b = fresh(); check(b.handedIn(doubled: true, detention: false) == [.letHimCook] && b.handedIn(doubled: false, detention: true) == [.detention], "Let him cook, detention")
var npc = game(.popquiz, 4000, 3000, guesses: "Pluto~0"); npc.players[1].guesses = "Pluto~0"
b = fresh(); check(play(b, npc).contains(.npc), "NPC")
b = fresh(); check(play(b, game(.popquiz, 4000, 3000, guesses: "7~1|8~1")) == [.sigma] && play(b, game(.popquiz, 4000, 3000, day: "e", guesses: "pass~0|8~1")).isEmpty, "Sigma, not with a hall pass")
b = fresh(); check(play(b, game(.globle, 25)) == [.asIf, .latchkey], "As if, latchkey kid")
b = fresh(); check(play(b, game(.globle, 5, 4)) == [.cooked, .talkToTheHand, .whatever], "Talk to the hand")
b = fresh(); for d in ["a", "b", "c"] { play(b, game(.globle, 5, 9, day: d)) }; check(b.earned[.daBomb] != nil, "Da bomb")
b = fresh(); check(play(b, game(.framed, 1, 3)) == [.noCap, .groovy] && play(b, game(.framed, 6, day: "e")) == [.farOut], "Groovy, far out")
b = fresh(); check(play(b, game(.framed, 7, 2)).contains(.okBoomer) && !play(b, game(.framed, 7, 3, day: "e")).contains(.okBoomer), "OK boomer")
b = fresh(); for d in 1...4 { at(String(format: "2026-12-%02dT12:00:00Z", d)); play(b, game(.framed, 3, day: "\(d)")) }; check(b.earned[.digIt] == nil, "four days isn't Can you dig it")
at("2026-12-05T12:00:00Z"); play(b, game(.framed, 3, day: "5")); check(b.earned[.digIt] != nil, "Can you dig it")
b = fresh(); at("2026-12-10T07:30:00Z"); check(play(b, game(.framed, 3)) == [.riseAndShine], "Rise and shine")
b = fresh(); check(play(b, game(.contexto, Game.gaveUp + 40)) == [.cantEven, .epicFail], "Epic fail")
b = fresh(); check(play(b, game(.contexto, 8)) == [.ftw] && play(b, game(.contexto, 13, day: "e")) == [.leet] && play(b, game(.contexto, 400, day: "f")) == [.lolwut], "FTW, 1337, lolwut")
b = fresh(); check(play(b, game(.contexto, 30, 80)) == [.pwned, .brb] && !play(b, game(.contexto, 30, 79, day: "e")).contains(.pwned), "Pwned by 50")

// 1.6.2: Globle, Framed and Contexto wait for their creators' OK.
check(Game.playable == [.krillion, .maptap, .kabloom, .popquiz, .dles], "only the cleared games show, Dles last")
check(Game.playable.map(\.unlockDays) == [0, 0, 0, 7, 0], "Pop Quiz still unlocks at 7 days")
check(Stamp.Edition.shown == [.starter, .genZ, .millennial, .genAlpha], "no stamp pages for hidden games")
check(Stamp.shown.count == 29 && Stamp.shown.allSatisfy { $0.edition.game?.isComingSoon != true }, "the stamp book counts only stamps you can get")

// Dec 12: a friend's guesses were missing on the scores screen. Their bubble had a score and emoji but no answers
// (an older app can't read Krillion's), so say so instead of leaving a gap.
do {
    var k = GameState(game: .krillion, day: "#150")
    k.players = [.init(id: "me", name: "Abs", score: 255, marks: "🐟🦑", guesses: "Dolphin~10|Saturn~60"),
                 .init(id: "sam", name: "Sam", score: 300, marks: "🫧⬛"),
                 .init(id: "kim", name: "Kim", score: 200)]
    check(k.missingGuesses.map(\.id) == ["sam"], "a shared score with no answers is flagged; a typed one isn't")
    // Friends' guesses survive the trip through the bubble and the log.
    let friendLog = GameLog(chatKey: "guesses-friend", defaults: defaults, now: { clock })
    let mine = GameLog(chatKey: "guesses-me", defaults: defaults, now: { clock })
    let first = mine.record(.init(id: "me", name: "Abs", score: 255, marks: "🐟🦑", guesses: "Dolphin~10|Saturn~60"), game: .krillion, day: "#150", opened: nil)
    let opened = friendLog.merge(GameLink.state(from: GameLink.url(for: first))!)
    let both = friendLog.record(.init(id: "sam", name: "Sam", score: 300, marks: "🫧⬛", guesses: "Penguin~30|—~0"), game: .krillion, day: "#150", opened: opened)
    let back = mine.merge(GameLink.state(from: GameLink.url(for: both))!)
    check(back.players.map { $0.guesses ?? "-" } == ["Dolphin~10|Saturn~60", "Penguin~30|—~0"], "you see your friend's guesses once they've played")
    check(back.missingGuesses.isEmpty, "nothing flagged when everyone's answers came through")
    var none = k; for i in none.players.indices { none.players[i].guesses = nil }
    check(none.missingGuesses.isEmpty, "no note when nobody's guesses were read (e.g. Kabloom)")
    // Kabloom answers come through now too, so a friend on an older app gets the same note.
    var kb = GameState(game: .kabloom, day: "#52", players: [
        .init(id: "me", name: "Abs", score: 7, marks: "🟩🟩🟩🟩🟩🟩🔥💥", guesses: "Ring~12667|—~-1", outOf: 8),
        .init(id: "sam", name: "Sam", score: 5, marks: "🟩🟩🟩🟩🟩💥", outOf: 8)])
    check(kb.missingGuesses.map(\.id) == ["sam"], "Kabloom flags a friend whose answers didn't come")
    kb.players[1].guesses = "Glove~8061|—~-1"
    check(kb.missingGuesses.isEmpty && kb.canSeeGuesses("me") && !kb.canSeeGuesses("kim"), "Kabloom guesses only for players who've played")
}

// Dec 13: whoever doesn't play before the day is over places last, as a 0, and the game still counts.
do {
    let iso = ISO8601DateFormatter()
    let dec12 = iso.date(from: "2026-12-12T18:00:00Z")!, dec13 = iso.date(from: "2026-12-13T18:00:00Z")!
    var k = GameState(game: .krillion, day: "#150", players: [p("Abs", 255), p("Sam", 300)]); k.date = "2026-12-12"
    check(!k.isFinished(expected: 3, now: dec12) && k.missedCount(expected: 3, now: dec12) == 0, "on the day, a missing friend is still waited for")
    check(k.isFinished(expected: 3, now: dec13) && k.missedCount(expected: 3, now: dec13) == 1, "the next day, the game is over and they missed it")
    check(k.isFinished(expected: 2, now: dec12), "everyone played: finished straight away")
    let late = iso.date(from: "2026-12-13T03:00:00Z")!   // 10 pm Dec 12 in New York
    check(!k.isOver(now: late), "Krillion's day ends at New York midnight")
    let m = GameState(game: .maptap, day: "December 12", players: [p("Abs", 664)])
    check(m.calendarDay(now: dec13) == "2026-12-12" && m.isOver(now: dec13) && !m.isOver(now: dec12), "MapTap's dates (no year) close too")
    let jan = iso.date(from: "2027-01-01T18:00:00Z")!
    check(GameState(game: .maptap, day: "December 31").calendarDay(now: jan) == "2026-12-31", "a December game read in January is last year's")
    check(!GameState(game: .krillion, day: "#148").isOver(now: dec13), "an old bubble with no date is never closed early")

    var club = Club(w: "2026-12-07")
    club.add(.init(game: .maptap, day: "December 11", winners: ["Kim"], players: ["Abs", "Sam", "Kim"]))
    check(club.missing(k, expected: 3, now: dec13) == ["Kim"], "the club names who missed it")
    check(club.missing(k, expected: 3, now: dec12).isEmpty, "nobody is named while the day is on")
    check(k.missedNames(expected: 4, club: club, now: dec13) == ["Kim", "Someone"], "unknown players show as Someone")
    var crowded = club; crowded.add(.init(game: .maptap, day: "December 10", winners: ["Lee"], players: ["Lee"]))
    check(crowded.missing(k, expected: 3, now: dec13).isEmpty, "with more candidates than gaps, nobody is guessed")
    let r = club.result(for: k, expected: 3, now: dec13)
    check(r.winners == ["Sam"] && r.players == ["Abs", "Sam", "Kim"], "the missed game counts as played (with 0) for Kim")
    club.add(r)
    let kim = club.standings.first { $0.name == "Kim" }!
    check(kim.played == 2 && kim.wins == 1, "Kim's missed day adds a game, no win")
    check(Club.Result(line: r.line) == r, "the line still reads on older versions (same four fields)")

    // Lower-is-better games: a missing player is still last, not best.
    var g = GameState(game: .globle, day: "2026-12-12", players: [p("Abs", 4), p("Sam", 9)])
    g.date = "2026-12-12"
    check(g.ranked.map(\.name) == ["Abs", "Sam"] && g.missedCount(expected: 3, now: dec13) == 1, "Globle: the missing player comes after the worst score")
}

// MapTap Versus: invite, first turn, second turn with MapTap's verdict.
do {
    let abs = VersusMatch.Side(id: "abs", name: "Abs", mt: "absmaps"), sam = VersusMatch.Side(id: "sam", name: "Sam", mt: "samgeo")
    let invite = VersusMatch(key: "k1", sides: [abs])
    check(invite.turn(for: "abs") == .waiting && invite.turn(for: "sam") == .open, "an invite: the host waits, a friend can accept")
    check(invite.playURL(for: "sam").absoluteString == "https://maptap.gg/versus?challenge=absmaps", "accepting opens MapTap's challenge screen aimed at the host")
    check(invite.headline == "Abs wants a MapTap Versus" && !invite.isFinished, "invite headline")

    let first = invite.adding(VersusPlay(challenge: "ch9", score: 907, rounds: [100, 98, 92]), me: sam)
    check(first.challenge == "ch9" && first.sides.map(\.name) == ["Abs", "Sam"] && first.sides[1].score == 907, "the first score and MapTap's match id go in")
    check(first.turn(for: "abs") == .yourTurn && first.turn(for: "sam") == .waiting && first.turn(for: "kim") == .watching, "then it's the host's turn")
    check(first.playURL(for: "abs").absoluteString == "https://maptap.gg/adventures?gametype=versus&challengeId=ch9", "the host goes straight into that match")
    check(first.headline == "Sam played. Abs, your turn" && first.winnerID == nil, "nobody has won yet")

    // Sam started the match, so in MapTap's reply Abs is the "opponent".
    let reply = VersusPlay(["versus": "played", "challenge": "ch9", "score": NSNumber(value: 884), "rounds": [NSNumber(value: 90)],
                            "me": "absmaps", "result": "CHALLENGER_WIN", "callerIsChallenger": false,
                            "challengerScore": NSNumber(value: 907), "opponentScore": NSNumber(value: 884)])!
    check(reply.outcome == .lost && reply.theirScore == 907 && reply.rounds == [90], "MapTap's reply reads from the loser's side")
    let done = first.adding(reply, me: abs)
    check(done.isFinished && done.winnerID == "sam" && done.headline == "Sam beats Abs 907 to 884", "finished: Sam wins")
    check(done.turn(for: "abs") == .finished && done.turn(for: "kim") == .finished, "everyone sees the result")

    let tie = first.adding(VersusPlay(challenge: "ch9", score: 907, theirScore: 907, outcome: .won), me: abs)
    check(tie.winnerID == "abs", "a tiebreak MapTap gave to you is a win, not a draw")
    let even = first.adding(VersusPlay(challenge: "ch9", score: 907), me: abs)
    check(even.winnerID == VersusMatch.draw && even.headline == "Abs and Sam draw 907 to 907", "same score and no verdict is a draw")
    check(VersusPlay(["challenge": "x", "score": NSNumber(value: 5), "result": "OPPONENT_WIN", "callerIsChallenger": true])?.outcome == .lost, "challenger loses on OPPONENT_WIN")
    check(VersusPlay(["challenge": "", "score": NSNumber(value: 5)]) == nil && VersusPlay(["challenge": "x"]) == nil, "no match id or score, nothing to send")

    // Started on MapTap's own page, then sent: the sender is the host and has played.
    let own = VersusMatch(key: "k2", sides: []).adding(VersusPlay(challenge: "ch10", score: 700, me: "absmaps"), me: .init(id: "abs", name: "Abs"))
    check(own.host.mt == "absmaps" && own.turn(for: "sam") == .yourTurn && own.turn(for: "abs") == .waiting, "a match started on MapTap: the friend's turn")

    let url = done.url
    check(url.host == "maptap.gg" && VersusMatch.from(url) == done && GameLink.state(from: url) == nil, "the bubble link round-trips and isn't a daily game")
    check(VersusMatch.from(GameLink.url(for: GameState(game: .maptap, day: "December 9"))) == nil, "a daily bubble isn't a Versus")
    check(first.sameMatch(as: done) && !done.sameMatch(as: own), "updates stay in one bubble")

    // The page hook: catches MapTap's submit and your nickname, and leaves MapTap's call alone.
    let vjs = JSContext()!
    vjs.evaluateScript("""
    var posted = []; var location = { hostname: 'maptap.gg' }; var window = this;
    window.webkit = { messageHandlers: { shared: { postMessage: function (m) { posted.push(m); } } } };
    function setInterval() {}
    window._versusNickname = 'absmaps';
    window._versusOpponentInfo = { opponentNickname: 'samgeo' };
    var calls = 0;
    window.versusService = { submitChallengeScore: function (id, score, rounds) { calls++; return Promise.resolve({ result: 'CHALLENGER_WIN', callerIsChallenger: false, challengerScore: 907, opponentScore: score }); } };
    """ + VersusScript.source + """
    var got = null; window.versusService.submitChallengeScore('ch9', 884, [{score: 90}, {score: 80}]).then(function (r) { got = r; });
    """)
    let posted = vjs.evaluateScript("JSON.stringify(posted)").toString() ?? ""
    let msgs = (try? JSONSerialization.jsonObject(with: Data(posted.utf8))) as? [[String: Any]] ?? []
    let played = msgs.first { $0["versus"] as? String == "played" }
    check(msgs.first?["me"] as? String == "absmaps", "the hook reports your MapTap name")
    check(played.flatMap(VersusPlay.init)?.score == 884 && played.flatMap(VersusPlay.init)?.outcome == .lost
          && played?["opponent"] as? String == "samgeo" && (played?["rounds"] as? [Int]) == [90, 80], "the hook reports the submitted score and MapTap's reply")
    check(vjs.evaluateScript("calls === 1 && got && got.opponentScore === 884").toBool(), "MapTap's own submit still runs and returns its answer")
    check(vjs.exception == nil, "Versus script runs cleanly")
}

// Dec 14: who has played so far. A phone only knows the bubbles it has opened (or that arrived while
// the app was open), so "today" is whatever it has seen, whoever played.
do {
    let t = ISO8601DateFormatter().date(from: "2026-12-14T17:00:00Z")!
    let sams = GameLog(chatKey: "sofar-sam", defaults: defaults, now: { t })
    check(sams.today(.krillion) == nil, "nothing seen yet, nobody to show")
    var absGame = GameState(game: .krillion, day: "#149", players: [p("abs", 300)])
    absGame.date = "2026-12-14"
    _ = sams.merge(absGame)
    check(sams.today(.krillion)?.players.map(\.name) == ["abs"], "a friend's bubble from today shows who played")
    check(sams.today(.maptap) == nil, "only that game")
    _ = sams.merge(GameState(game: .maptap, day: "December 13", players: [p("abs", 700)]))
    check(sams.today(.maptap) == nil, "yesterday's game isn't today's")
    let joined = sams.record(p("sam", 250), game: .krillion, day: "#149", opened: nil)
    check(joined.players.map(\.name) == ["abs", "sam"], "starting from the drawer still joins the game this phone has seen")
    check(GameState.nameList(["Abs"]) == "Abs" && GameState.nameList(["Abs", "Sam"]) == "Abs and Sam"
          && GameState.nameList(["Abs", "Sam", "Kim"]) == "Abs, Sam and Kim"
          && GameState.nameList(["A", "B", "C", "D", "E", "F"]) == "A, B, C and 3 more", "names read naturally")
}

// Dec 15: friends showed as "Player". A name set later reaches games already under way.
do {
    let t = ISO8601DateFormatter().date(from: "2026-12-15T17:00:00Z")!
    let mine = GameLog(chatKey: "names", defaults: defaults, now: { t })
    func named(_ id: String, _ name: String, _ score: Int) -> GameState.Player { .init(id: id, name: name, score: score) }
    _ = mine.record(named("me", "Abs", 300), game: .krillion, day: "#150", opened: nil)
    var s = mine.merge(GameState(game: .krillion, day: "#150", players: [named("sam", "Player", 200)]))
    check(s.players.map(\.name) == ["Abs", "Player"], "an unnamed friend shows as Player")
    s = mine.merge(GameState(game: .krillion, day: "#150", players: [named("sam", "Sam", 200)]))
    check(s.players.map(\.name) == ["Abs", "Sam"], "their name replaces Player once they set it")
    s = mine.merge(GameState(game: .krillion, day: "#150", players: [named("sam", "Player", 200)]))
    check(s.players.map(\.name) == ["Abs", "Sam"], "an old bubble doesn't undo a real name")
    s = mine.record(named("me", "Abhi", 300), game: .krillion, day: "#150", opened: nil)
    check(s.players.map(\.name) == ["Abhi", "Sam"] && s.players[0].score == 300, "renaming yourself keeps your score")
}

// Dec 15: guesses show to whoever has played, before the whole chat is done; never to someone still to play.
do {
    var g = GameState(game: .krillion, day: "#150", players: [.init(id: "abs", name: "Abs", score: 300, guesses: "Dolphin~10")])
    check(g.canSeeGuesses("abs") && !g.canSeeGuesses("sam"), "only players who've played see guesses")
    g.record(.init(id: "sam", name: "Sam", score: 200, guesses: "Penguin~30"))
    check(g.canSeeGuesses("sam") && g.waitingCount(expected: 3) == 1, "Sam sees them as soon as Sam plays, with Kim still to go")
    check(!g.canSeeGuesses("kim"), "Kim, still to play, doesn't")
    check(GameState.needsName("") && GameState.needsName("   ") && !GameState.needsName("Abs"), "asks for a name only when none is set")
}

// Dec 16: Dles, any of the daily games on dles.aukspot.com, scored from whatever the game shares.
do {
    let wordle = Dle(url: URL(string: "https://www.nytimes.com/games/wordle/index.html")!, name: "NYT Wordle")
    let worldle = Dle(url: URL(string: "https://worldle.teuteuf.fr/")!, name: "Worldle\nGuess the country from its shape")
    func dle(_ s: String, _ d: Dle = wordle) -> String {
        ShareParser.dle(s, dle: d).map { "\($0.day ?? "-") \($0.score) \($0.format()) \($0.marks ?? "-")" } ?? "nil"
    }
    check(dle("Wordle 1,642 4/6\n\n⬛🟨⬛⬛⬛\n🟨⬛🟩⬛⬛\n🟩🟩🟩⬛🟩\n🟩🟩🟩🟩🟩") == "#1642 4 4/6 🟨🟨🟨🟩", "Wordle: guesses out of 6, puzzle number before it")
    check(dle("Wordle 1,642 X/6*\n\n⬛⬛⬛⬛⬛") == "#1642 7 X/6 ⬛", "Wordle miss is X, ranked after 6")
    check(ShareParser.dle("Wordle 1,642 X/6", dle: wordle).map { $0.dle!.isMiss($0.score) } == true, "X counts as a miss")
    check(dle("#Worldle #1234 (16.12.2026) 3/6 (100%)\n🟩🟩🟩🟩🟨⬅️\n🟩🟩🟩🟩🟩🎉", worldle) == "#1234 3 3/6 🟨🟩", "Worldle: a date with dots isn't the score")
    check(dle("Flagle 12/16/2026 2/6") == "- 2 2/6 -", "a date with slashes isn't the score")
    check(dle("Connections\nPuzzle #567\n🟨🟨🟨🟨\n🟦🟪🟦🟦\n🟦🟦🟦🟦\n🟩🟩🟩🟩\n🟪🟪🟪🟪") == "#567 5 5 tries 🟨⬛🟦🟩🟪", "no number: one row per try")
    check(dle("I scored 1,250 points on TimeGuessr #88") == "#88 1250 1,250 -", "points: more is better")
    check(dle("Daily trivia #12: 8/10 correct!") == "#12 8 8/10 -", "right answers out of 10: more is better")
    check(dle("Semantle #1400 ✅ got it in 57 guesses") == "#1400 57 57 tries -", "got it in N guesses")
    check(dle("Check out this fun game!") == "nil" && dle("") == "nil", "other text isn't a score")
    // The club's own games use their own readers, even when picked from dles.
    let framedDle = Dle(url: URL(string: "https://framed.wtf/")!)
    check(dle("Framed #1735\n🎥 🟥 🟥 🟩 ⬛ ⬛ ⬛\n\nhttps://framed.wtf", framedDle) == "#1735 3 3/6 🟥🟥🟩⬛⬛⬛", "Framed from dles reads like Framed")

    check(Dle.guessName(URL(string: "https://www.nytimes.com/games/wordle/index.html")!) == "Wordle"
          && Dle.guessName(URL(string: "https://worldle.teuteuf.fr/")!) == "Worldle"
          && Dle.guessName(URL(string: "https://jackli.gg/chessle")!) == "Chessle", "a name from the link when there's no link text")
    check(worldle.n == "Worldle", "link text keeps just its first line")
    check(Dle(url: URL(string: "https://nytimes.com/games/wordle/?ref=x#top")!).id == wordle.id, "same game whatever the page address")
    check(wordle.sameSite(URL(string: "https://www.nytimes.com/games/wordle/stats")!) && !wordle.sameSite(URL(string: "https://worldle.teuteuf.fr")!), "same site")
    check(Dle.isDirectory(Dle.directory) && !Dle.isDirectory(URL(string: "https://estimate-me.aukspot.com")!), "the list isn't a game")
    check(Game.playable.last == .dles && Game.dles.unlockDays == 0 && !Game.dles.isComingSoon, "Dles is open from the start, last in the list")

    // Ranking: fewer guesses wins; a miss never wins.
    var w = wordle; w.lo = true; w.m = 6
    var g = GameState(game: .dles, day: "#1642", players: [p("abs", 4), p("sam", 3), p("kim", 7)], dle: w)
    check(g.ranked.map(\.id) == ["sam", "abs", "kim"] && g.winnerLine == "sam wins NYT Wordle #1642", "fewer guesses wins")
    check(g.format(7) == "X/6" && g.format(3) == "3/6" && !g.higherIsBetter, "Wordle scores read as guesses")
    g.players = [p("abs", 7), p("sam", 7)]
    check(g.winners.isEmpty, "nobody wins when everyone missed")
    var pts = worldle; pts.lo = false
    check(GameState(game: .dles, day: "2026-12-16", players: [p("abs", 300), p("sam", 900)], dle: pts).ranked.first?.id == "sam", "points: more wins")
    check(GameState(game: .dles, day: "2026-12-16", dle: worldle).title == "Worldle · Dec 16", "a dated dle is titled by its name")

    // Two dles on the same day are two games; the same dle is one game, whatever page it was on.
    let t = ISO8601DateFormatter().date(from: "2026-12-16T17:00:00Z")!
    let dl = GameLog(chatKey: "dles", defaults: defaults, now: { t })
    let a = dl.record(p("abs", 4), game: .dles, day: "#1642", opened: nil, dle: w)
    let b = dl.record(p("abs", 3), game: .dles, day: nil, opened: nil, dle: worldle)
    check(a.players.count == 1 && b.players.count == 1 && !a.sameGame(as: b), "Wordle and Worldle stay apart")
    check(dl.playedToday(.dles, by: "abs", dle: w)?.title == "NYT Wordle #1642" && dl.playedToday(.dles, by: "abs", dle: worldle)?.day == "2026-12-16", "played today is per dle")
    check(dl.playedToday(.dles, by: "abs") == nil && dl.playedToday(.krillion, by: "abs") == nil, "no dle named, nothing played")
    let samWordle = Dle(url: URL(string: "https://nytimes.com/games/wordle/")!, name: "Wordle")
    let joined = dl.merge(GameState(game: .dles, day: "#1642", players: [p("sam", 3)], dle: samWordle))
    check(joined.players.map(\.id) == ["abs", "sam"] && joined.dle?.lo == true, "a friend's Wordle joins yours and keeps how it scores")
    check(dl.today(.dles, dle: samWordle)?.players.count == 2, "who has played so far, for this dle")

    // The bubble carries the dle and opens it for friends without the app.
    let link = GameLink.url(for: joined)
    check(link.host == "www.nytimes.com" && GameLink.state(from: link)?.dle?.id == wordle.id, "the bubble's link is the dle itself")
    let oldBubble = GameState(game: .krillion, day: "#150")
    check(GameLink.state(from: GameLink.url(for: oldBubble))?.dle == nil && oldBubble.sameGame(as: GameState(game: .krillion, day: "#150")), "other games' bubbles are unchanged")

    // The leaderboard counts each dle game once, under its own name.
    var club = Club(w: "2026-12-14")
    club.add(Club.Result(state: joined))
    club.add(Club.Result(state: GameState(game: .dles, day: "#1642", players: [p("abs", 2), p("sam", 5)], dle: { var x = worldle; x.lo = true; return x }())))
    check(club.results.count == 2 && club.results.map(\.day) == ["nytimes.com/games/wordle #1642", "worldle.teuteuf.fr #1642"], "Wordle and Worldle are two games on the board")
    club.add(Club.Result(state: GameState(game: .dles, day: "#1642", players: joined.players, dle: { var x = samWordle; x.lo = true; x.m = 6; return x }())))
    check(club.results.count == 2, "one game named two ways (NYT Wordle, Wordle) counts once")
    var commas = Club(w: "2026-12-14")
    let odd = Club.Result(game: .dles, day: "a,b|c #1", winners: ["abs"], players: ["abs"])
    commas.add(odd); commas.add(odd); commas.merge(commas)
    check(commas.r.count == 1 && commas.standings.first?.wins == 1, "a day with a comma or | is still added once")
    check(club.standings.first { $0.name == "sam" }?.winsByGame[.dles] == 1 && club.standings.first { $0.name == "abs" }?.wins == 1, "dle wins count on the leaderboard")
}

// Dec 16: share texts of popular dles (formats from players' posts), read without anyone playing them.
do {
    let any = Dle(url: URL(string: "https://example.com/")!, name: "Any")
    let cases: [(String, String, String)] = [
        ("Wordle", "Wordle 1,642 4/6\n\n⬛🟨⬛⬛⬛\n🟨⬛🟩⬛⬛\n🟩🟩🟩⬛🟩\n🟩🟩🟩🟩🟩", "#1642 4 4/6"),
        ("Wordle new", "Wordle 2,006 3/6*\n\n⬛🟨⬛⬛⬛\n🟩🟩⬛🟩⬛\n🟩🟩🟩🟩🟩", "#2006 3 3/6"),
        ("Connections", "Connections\nPuzzle #567\n🟨🟨🟨🟨\n🟦🟪🟦🟦\n🟦🟦🟦🟦\n🟩🟩🟩🟩\n🟪🟪🟪🟪", "#567 5 5 tries"),
        ("Strands", "Strands #276\n“Fly me to the moon”\n💡🔵🔵🟡\n🔵🔵", "#276 1 1 hint"),
        ("Worldle", "#Worldle #1047 (05.12.2024) 3/6 (100%)\n🟩🟩🟩🟩🟨↖️\n🟩🟩🟩🟩🟩🎉\n\nhttps://worldle.teuteuf.fr", "#1047 3 3/6"),
        ("Flagle", "#Flagle #866 (01.06.2024) 2/6\n🟩🟩🟥\n🟩🟩🟩\n\nhttps://www.flagle.io", "#866 2 2/6"),
        ("Nerdle", "nerdlegame 712 3/6\n\n🟪⬛🟪🟪⬛🟩🟪⬛\n🟩🟩🟩🟩🟩🟩🟩🟩", "#712 3 3/6"),
        ("Mathler", "Mathler #1024 3/6\n\n🟨⬛🟩⬛🟨⬛\n🟩🟩🟩🟩🟩🟩", "#1024 3 3/6"),
        ("Heardle", "#Heardle #123\n\n🔉🟥⬛🟩⬜⬜⬜\n\n#Heardle @heardle", "#123 3 3/6"),
        ("Bandle", "Bandle #500 3/6\n⬛🟥🟩⬜⬜⬜\nFound: 3/6 (50%)\n#Bandle #Heardle", "#500 3 3/6"),
        ("Costcodle", "Costcodle #489 3/6\n⬆️🟥\n⬇️🟨\n✅\nhttps://costcodle.com", "#489 3 3/6"),
        ("Travle", "#travle #456 +2\n🟩🟩🟧✅\nhttps://travle.earth", "#456 2 +2"),
        ("TimeGuessr", "TimeGuessr #452 38,742/50,000\n🌎🟩⬛️⬛️ 📅🟩🟩🟨\nhttps://timeguessr.com", "#452 38742 38,742/50,000"),
        ("Spotle", "Spotle #874🎧\n\n⬜⬜⬜🟩\n\nspotle.io", "#874 4 4 tries"),
        ("Semantle", "I solved Semantle #1400 in 57 guesses. My first guess had a similarity of 12.5.", "#1400 57 57 tries"),
        ("PokeDoku", "PokeDoku 🔴\nScore: 7/9\nUniqueness: 123\n⬜🟩🟩\n🟩🟩🟩\n🟩⬜🟩", "- 7 7/9"),
        ("Immaculate Grid", "Immaculate Grid 345 7/9:\nRarity: 456\n⬜🟩🟩\n🟩🟩🟩\n🟩⬜🟩", "#345 7 7/9"),
        ("Waffle", "#waffle1618 2/5\n\n🟩🟩🟩🟩🟩\n🟩⭐🟩⬜🟩\n🟩🟩🟩🟩🟩\n🟩⬜🟩⭐🟩\n🟩🟩🟩🟩🟩\n\n🔥 streak: 2\nwafflegame.net", "#1618 2 2/5"),
        ("Quordle", "Daily Quordle 1034\n6️⃣5️⃣\n4️⃣8️⃣\nm-w.com/games/quordle/\n⬜🟨⬜⬜🟩", "- 23 23 tries"),
        ("Quordle miss", "Daily Quordle 1034\n6️⃣🟥\n4️⃣8️⃣\nm-w.com/games/quordle/", "- 28 28 tries"),
        ("Tradle", "#Tradle #812 3/6\n🟩🟩🟩🟩🟨\n🟩🟩🟩🟩🟩\nhttps://oec.world/en/tradle", "#812 3 3/6"),
        ("Angle", "#Angle #619 3/4\n⬆️⬆️⬇️: 🎉\nhttps://angle.wtf", "#619 3 3/4"),
        ("Chronophoto", "I got a score of 4,321 on today's Chronophoto: 12/16/2024 #chronophoto", "- 4321 4,321"),
        ("Metazooa", "🐾 Metazooa Animal #123 🐾\nI figured it out in 6 guesses!\n🟥🟥🟥🟥🟥🟩", "#123 6 6 tries"),
        ("GuessTheGame", "🎮 #GuessTheGame #1010\n\n🎮 🟥 🟥 🟩 ⬜ ⬜ ⬜\n\n#ScreenshotSleuth", "#1010 3 3/6"),
        ("LoLdle", "I've solved today's #LoLdle classic mode in 5 tries!\n🟥🟥🟩🟥🟥", "- 5 5 tries"),
        ("Daily Akari", "Daily Akari 😊 #456\n✅Solved in 1:23", "#456 83 1:23"),
        ("NYT Mini", "I solved the 12/16/2024 New York Times Mini Crossword in 0:42!", "- 42 0:42"),
        ("Zip", "Zip #123 | 0:25 🏁\nWith 1 backtrack", "#123 25 0:25"),
        ("One up", "One up Puzzle #1001 (7x7)\nFinished in 1 minute 40 seconds", "#1001 100 1:40"),
        ("Minute Cryptic", "Minute Cryptic - 15 December, 2026\nSolved in 5m 21s with no hints", "- 321 5:21"),
        ("Countryle", "#Countryle 123\nGuessed in 4 tries.\n🟩🟩🟩🟩🟩", "- 4 4 tries"),
        ("FoodGuessr", "FoodGuessr 16 Dec 2024\nTotal score: 12,500 / 15,000", "- 12500 12,500/15,000"),
        ("Squaredle", "Squaredle 12/16 ⭐️\nI found\n 27/27 words\nsquaredle.app", "- 27 27/27"),
        ("FoxiMax", "FoxiMax #1571 6/8", "#1571 6 6/8"),
        ("SMUSH", "SMUSH #169\nPerfect score! 671 points", "#169 671 671"),
        ("Emovi", "Emovi #123\n🟥🟩⬜\nhttps://emovi.teuteuf.fr", "#123 2 2/3"),
        ("Hexcodle", "I got Hexcodle #123 in 3! Score: 93%", "#123 93 93"),
        ("Wordle loss", "Wordle 1,642 X/6\n\n⬛⬛⬛⬛⬛", "#1642 7 X/6"),
        ("TimeTurtle", "TimeTurtle #43\nScore: 743/1000", "#43 743 743/1,000"),
    ]
    for (name, text, want) in cases {
        let got = ShareParser.dle(text, dle: any).map { "\($0.day ?? "-") \($0.score) \($0.format())" } ?? "nil"
        check(got == want, "\(name) share reads as \(want) (got \(got))")
    }
    var strands = any; strands.lo = true; strands.t = "hints"
    check(GameState(game: .dles, day: "#276", players: [p("abs", 2), p("sam", 0)], dle: strands).winners.map(\.id) == ["sam"], "no hints beats two")
}

// The dles list tells us the name of the game tapped.
do {
    let page = JSContext()!
    page.evaluateScript("""
      var posted = [], handler = null;
      var location = { hostname: 'dles.aukspot.com' };
      var document = { addEventListener: function (t, f) { if (t === 'click') handler = f; } };
      var window = { webkit: { messageHandlers: { shared: { postMessage: function (m) { posted.push(m); } } } } };
    """)
    page.evaluateScript(DlesScript.source)
    page.evaluateScript("""
      var link = { href: 'https://worldle.teuteuf.fr/', hostname: 'worldle.teuteuf.fr', innerText: 'Worldle\\nGuess the country', getAttribute: function () { return null; } };
      handler({ target: { closest: function () { return link; } } });
      handler({ target: { closest: function () { return { href: 'https://dles.aukspot.com/category/words', hostname: 'dles.aukspot.com', getAttribute: function () { return null; } }; } } });
    """)
    check(page.evaluateScript("posted.length + ' ' + posted[0].dlePick.split('\\n')[0] + ' ' + posted[0].url").toString() == "1 Worldle https://worldle.teuteuf.fr/", "the dles list reports the game tapped, not its own pages")
    check(page.exception == nil, "dles list script runs cleanly")
}

// Tester log: a first name, the build and the phone, once per session.
do {
    let d = UserDefaults(suiteName: "kc.tests.tester")!
    d.removePersistentDomain(forName: "kc.tests.tester")
    var t = ISO8601DateFormatter().date(from: "2026-12-15T18:00:00Z")!
    let tl = TesterLog(defaults: d, now: { t })
    check(tl.needsName, "a new install asks who's testing")
    check(tl.entryForOpen(version: "1.9.0", build: "20", device: "iPhone17,1", os: "27.2.1", debug: false) == nil, "nothing is sent before the name question is answered")
    tl.answer("  Priya  ")
    check(!tl.needsName && tl.name == "Priya", "the name is saved, trimmed")
    let first = tl.entryForOpen(version: "1.9.0", build: "20", device: "iPhone17,1", os: "27.2.1", debug: false, force: true)
    check(first?.name == "Priya" && first?.build == "20" && first?.app_version == "1.9.0" && first?.device_model == "iPhone17,1" && first?.ios_version == "27.2.1", "the first row has name, version, build, phone and iOS")
    let json = String(decoding: try! JSONEncoder().encode(first!), as: UTF8.self)
    check(Set((try! JSONSerialization.jsonObject(with: Data(json.utf8)) as! [String: Any]).keys) == ["install_id", "session_id", "name", "app_version", "build", "device_model", "ios_version", "is_debug"], "the row holds only those fields")
    t = t.addingTimeInterval(5 * 60)
    check(tl.entryForOpen(version: "1.9.0", build: "20", device: "iPhone17,1", os: "27.2.1", debug: false) == nil, "reopening within 10 minutes is the same session")
    t = t.addingTimeInterval(6 * 60)
    let second = tl.entryForOpen(version: "1.9.0", build: "20", device: "iPhone17,1", os: "27.2.1", debug: false)
    check(second != nil && second?.session_id != first?.session_id && second?.install_id == first?.install_id, "a later open is a new session on the same install")
    check(tl.entryForOpen(version: "1.9.1", build: "21", device: "iPhone17,1", os: "27.2.1", debug: false)?.build == "21", "a new build logs straight away")
    tl.answer(String(repeating: "x", count: 60))
    check(tl.name?.count == 40, "long names are cut to 40 characters")
    let skipper = TesterLog(defaults: UserDefaults(suiteName: "kc.tests.tester2")!, now: { t })
    skipper.defaults.removePersistentDomain(forName: "kc.tests.tester2")
    skipper.answer("   ")
    check(!skipper.needsName && skipper.name == nil, "skipping counts as answered, with no name")
    check(skipper.entryForOpen(version: "1.9.0", build: "20", device: "iPhone15,4", os: "26.6.1", debug: false, force: true) == nil, "a skip sends nothing, even straight away")
    check(skipper.entryForOpen(version: "1.9.1", build: "21", device: "iPhone15,4", os: "26.6.1", debug: false) == nil, "a skip sends nothing on later builds either")
    check(TesterLogSink.endpoint.isEmpty || TesterLogSink.request(for: first!)?.value(forHTTPHeaderField: "Prefer") == "return=minimal", "the request asks for nothing back")
    // One name for both, but only after a yes.
    let named = TesterLog(defaults: UserDefaults(suiteName: "kc.tests.tester3")!, now: { t })
    named.defaults.removePersistentDomain(forName: "kc.tests.tester3")
    named.follow(chatName: "Sam")
    check(named.needsName && named.name == nil, "someone who already has a name still sees the card")
    check(named.entryForOpen(version: "1.9.0", build: "20", device: "iPhone17,1", os: "27.2.1", debug: false, force: true) == nil, "and nothing is sent before they answer it")
    named.answer("Sam")
    named.follow(chatName: "Samwise")
    check(named.name == "Samwise", "after a yes, renaming yourself updates the log")
    named.follow(chatName: "  ")
    check(named.name == "Samwise", "clearing the name box doesn't wipe the log's name")
    skipper.follow(chatName: "Kim")
    check(!skipper.needsName && skipper.name == nil && skipper.entryForOpen(version: "1.9.0", build: "20", device: "iPhone15,4", os: "26.6.1", debug: false, force: true) == nil, "naming yourself after a skip doesn't turn the log on")
    d.removePersistentDomain(forName: "kc.tests.tester")
    skipper.defaults.removePersistentDomain(forName: "kc.tests.tester2")
    named.defaults.removePersistentDomain(forName: "kc.tests.tester3")
}

// Debug log: nothing leaves before Save, a skip throws it all away, a daily cap, App Store builds have none of it.
do {
    func fresh(_ name: String) -> UserDefaults {
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }
    var t = ISO8601DateFormatter().date(from: "2026-12-16T18:00:00Z")!
    let yes = TesterLog(defaults: fresh("kc.tests.debug1"), now: { t })
    let log = DebugLog(tester: yes, version: "1.12.0", build: "25", debug: false, now: { t })
    check(log.record(.event, "play", game: "krillion"), "events are noted while the card is still up")
    check(log.takeBatch().isEmpty && log.waitingCount == 1, "but nothing is ready to send before the card is answered")
    yes.answer("Priya")
    log.record(.error, "capture_failed", game: "maptap", detail: "www.maptap.gg December 16 / 85 68 / Final skore: 664")
    let batch = log.takeBatch()
    check(batch.map(\.event) == ["play", "capture_failed"] && log.waitingCount == 0, "after Save, what was noted goes out together")
    check(batch[1].kind == .error && batch[1].game == "maptap" && batch[1].detail?.contains("Final skore") == true, "a score the app couldn't read keeps its game and share text")
    check(batch.allSatisfy { $0.build == "25" && $0.app_version == "1.12.0" && $0.install_id == yes.installID && $0.session_id == log.sessionID }, "rows carry the build, version, install and session")
    let rows = try! JSONSerialization.jsonObject(with: DebugLog.request(for: batch)!.httpBody!) as! [[String: Any]]
    let keys = Set(["install_id", "session_id", "at", "app_version", "build", "kind", "event", "game", "detail", "is_debug"])
    check(rows.count == 2 && rows.allSatisfy { Set($0.keys) == keys }, "every row has the same keys (empty ones as null), so the batch is accepted")
    check(rows[0]["detail"] is NSNull && !rows.contains { $0["name"] != nil }, "no name in debug rows; the install id links to the tester log")
    check(DebugLog.request(for: [])  == nil, "an empty batch sends nothing")
    check(DebugLog.request(for: batch)?.value(forHTTPHeaderField: "Prefer") == "return=minimal", "the request asks for nothing back")
    log.record(.error, "capture_failed", detail: String(repeating: "x", count: 5000))
    check(log.takeBatch().first?.detail?.count == DebugLog.maxDetail, "long share text is cut")

    // Daily cap.
    var sent = 0
    for _ in 0..<(DebugLog.maxPerDay + 20) where log.record(.event, "play") { sent += 1 }
    check(sent == DebugLog.maxPerDay - 3, "no more than the daily cap per phone")
    t = t.addingTimeInterval(24 * 3600)
    check(log.record(.event, "play"), "the cap resets the next day")
    _ = log.takeBatch()

    // Skip.
    let no = TesterLog(defaults: fresh("kc.tests.debug2"), now: { t })
    let skipLog = DebugLog(tester: no, version: "1.12.0", build: "25", debug: false, now: { t })
    skipLog.record(.event, "open")
    no.answer(nil)
    check(skipLog.takeBatch().isEmpty && skipLog.waitingCount == 0, "a skip throws away what was noted while the card was up")
    check(!skipLog.record(.error, "load_failed") && skipLog.takeBatch().isEmpty, "and nothing is noted or sent after a skip")
    no.follow(chatName: "Kim")
    check(!skipLog.record(.event, "play"), "naming yourself after a skip doesn't turn it on")

    // Waiting room is capped.
    let waiting = DebugLog(tester: TesterLog(defaults: fresh("kc.tests.debug3"), now: { t }), version: "1", build: "1", debug: true, now: { t })
    for _ in 0..<(DebugLog.maxWaiting + 10) { waiting.record(.event, "open") }
    check(waiting.waitingCount == DebugLog.maxWaiting, "only a few events wait for the card")

    // Said yes to the old card (before the debug log): asked again, once.
    let old = fresh("kc.tests.debug4")
    old.set(true, forKey: TesterLog.askedKey)
    old.set("Sam", forKey: TesterLog.nameKey)
    let oldYes = TesterLog(defaults: old, now: { t })
    check(oldYes.needsName && !oldYes.saidYes, "a yes to the old card sees the new card once")
    check(oldYes.entryForOpen(version: "1.12.0", build: "25", device: "iPhone17,1", os: "27.2", debug: false, force: true) == nil, "and the tester log waits for that answer too")
    oldYes.answer("Sam")
    check(!oldYes.needsName && oldYes.saidYes, "answered: not asked again")
    let oldNo = fresh("kc.tests.debug5")
    oldNo.set(true, forKey: TesterLog.askedKey)
    check(!TesterLog(defaults: oldNo, now: { t }).needsName, "a skip on the old card stays a skip (not asked again)")
    for n in 1...5 { UserDefaults.standard.removePersistentDomain(forName: "kc.tests.debug\(n)") }
}

defaults.removePersistentDomain(forName: suite)
do {
    let suiteID = "weekly-tests-" + UUID().uuidString
    let isolated = UserDefaults(suiteName:suiteID)!
    defer { isolated.removePersistentDomain(forName:suiteID) }
    let book = WeeklyPrizes(chat:"duel",defaults:isolated)
    precondition(book.pull("1") == nil)
    book.grant(["1","1","2"])
    let ids = book.pull("1")!
    book.grant(["1"])
    precondition(ids.count == 2 && ids[0] != ids[1] && book.receipts == ["1":ids[0],"1#2":ids[1],"2":-1] && book.pull("1") == nil)
    precondition(WeeklyPrizes(chat:"other",defaults:isolated).receipts.isEmpty)
}

do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let book = WeeklyPrizes(chat:"a", defaults:store)
    book.grant(["week"])
    book.mark(-1)
    book.mark(150)
    precondition(book.played.isEmpty)
    let slot = book.pull("week")![0]
    book.mark(slot)
    book.mark(slot)
    precondition(book.played[String(slot)] == 1 && book.receipts["week"] == slot)
    precondition(WeeklyPrizes(chat:"b", defaults:store).played.isEmpty)
    book.mark(slot, undo:true)
    book.mark(slot, undo:true)
    precondition(book.played[String(slot)] == 0)
}
do {
    precondition(Card.deck.count == 150)
    precondition(WeeklyPrizes.pools.flatMap { $0 }.sorted() == Array(0..<150), "every card is in exactly one pack")
    for pool in WeeklyPrizes.pools { precondition(Set(pool.map { Card.deck[$0].tier }) == Set([0,1,2])) }
    precondition(Set(Card.deck.map(\.title)).count == 150 && Set(Card.deck.map(\.task)).count == 150)
    // Favors read on from "Sam owes you…"; replies are whole sentences.
    for card in Card.deck {
        precondition(!card.title.isEmpty && !card.task.isEmpty)
        if card.reply { precondition(card.task.hasSuffix("."), card.title) }
        else { precondition(card.task.first!.isLowercase || card.task.first!.isNumber, card.title) }
    }
    precondition(Card.deck.filter(\.reply).count == 10)
    check(true, "150 different cards, each in one pack, every pack with every rarity")
}

// The new deck seals every pack opened before it, once.
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let old = "weekly.prizes.1.chat"
    store.set(["2026-W50": 12, "2026-W51": 164, "2026-W52": -1, "free": 103], forKey: old)
    store.set(["12": 1], forKey: old + ".played")
    store.set(["2026-W52": [1, 2, 3, 104]], forKey: old + ".offers")
    store.set(true, forKey: WeeklyPrizes.freebieMarker)
    let book = WeeklyPrizes(chat:"chat", defaults:store)
    precondition(book.receipts == ["2026-W50": -1, "2026-W51": -1, "2026-W52": -1, "free": -1], "won and free packs are all sealed again, none lost")
    precondition(book.played.isEmpty && book.offers.isEmpty && book.justResealed)
    precondition(!book.grantFreebie(), "nobody gets a second free pack out of it")
    let kept = book.pull("2026-W51", pack: 3)!
    precondition(kept.allSatisfy { Card.deck[$0].pack == 3 } && !book.justResealed)
    book.grant(["2026-W50", "2026-W53"])
    let after = WeeklyPrizes(chat:"chat", defaults:store).receipts
    precondition(after == ["2026-W50": -1, "2026-W51": kept[0], "2026-W51#2": kept[1], "2026-W52": -1, "2026-W53": -1, "free": -1], "a pack opened after the reset stays open")
    precondition(!WeeklyPrizes(chat:"new", defaults:store).justResealed)
    check(true, "opened packs are sealed again once, and no pack is lost")
}

// A played card names who owes it, travels in its bubble, and gets finished or answered there.
do {
    let favor = Card.deck.firstIndex { !$0.reply }!, reply = Card.deck.firstIndex { $0.reply }!
    let sent = CardPlay(card: favor, by: "A", name: "Abs", to: "  Sam ")
    check(CardPlay.from(sent.url) == sent && sent.url.absoluteString.count < 5000, "a card survives its bubble's link")
    check(sent.line == "Abs, Sam owes you" && sent.headline == sent.line, "the card names the friend who owes it")
    check(CardPlay(card: favor, by: "A", name: "Player", to: "Sam").line == "Sam owes you", "no \"Player\" on a card")
    check(sent.isMine("A") && !sent.isMine("B"), "only the player's own phone waits on the friend")
    let answered = sent.replying(reply)
    check(answered.key == sent.key && answered.headline == "Sam replied: \(Card.deck[reply].title)", "a friend can answer with a reply card")
    check(sent.replying(favor) == sent, "a favor can't be used as a reply")
    let done = CardPlay.from(answered.finished().url)!
    check(done.done && done.key == sent.key && done.headline == "Sam did it!", "I did it finishes the same card")
    check(done.replying(reply) == done, "a finished card stays finished")
    check(CardPlay.from(CardPlay(card: 9999, by: "A", name: "Abs", to: "Sam").url) == nil, "a card from a newer deck is left alone")
    check(CardPlay.from(GameLink.url(for: GameState(game: .krillion, day: "2026-12-27", players: []))) == nil && GameLink.state(from: sent.url) == nil && VersusMatch.from(sent.url) == nil, "card, game and Versus bubbles don't get mixed up")
}
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let favor = Card.deck.firstIndex { !$0.reply }!, reply = Card.deck.firstIndex { $0.reply }!
    store.set(["1": reply, "2": favor, "3": reply], forKey: "weekly.prizes.2.r")
    let book = WeeklyPrizes(chat:"r", defaults:store)
    precondition(book.unplayedReplies == [reply])
    book.mark(reply); precondition(book.unplayedReplies == [reply])
    book.mark(reply); precondition(book.unplayedReplies.isEmpty)
    check(true, "a reply card can be used once per copy")
}

// Opening a pack shows five different cards from that pack, saved until two are kept.
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let book = WeeklyPrizes(chat:"pick",defaults:store)
    precondition(book.offer("1",pack:0) == nil)
    book.grant(["1","2"])
    for pack in 0..<4 {
        let other = WeeklyPrizes(chat:"pick\(pack)",defaults:store)
        other.grant(["9"])
        let five = other.offer("9",pack:pack)!
        precondition(five.count == 5 && Set(five).count == 5)
        precondition(five.allSatisfy { WeeklyPrizes.pools[pack].contains($0) })
    }
    let five = book.offer("1",pack:2)!
    precondition(book.offer("1",pack:0) == five && book.offers["1"] == five, "leaving and coming back shows the same five")
    let other = Card.deck.indices.first { !five.contains($0) }!
    precondition(!book.choose("1",[five[0]]) && !book.choose("1",[five[0],five[0]]) && !book.choose("1",Array(five.prefix(3))), "exactly two different cards")
    precondition(!book.choose("1",[five[0],other]) && !book.choose("2",[five[0],five[1]]) && book.receipts["1"] == -1)
    precondition(book.choose("1",[five[2],five[4]]) && book.receipts["1"] == five[2] && book.receipts["1#2"] == five[4])
    precondition(book.offers["1"] == nil && book.offer("1",pack:2) == nil && !book.choose("1",[five[1],five[3]]))
    precondition(book.receipts["2"] == -1 && book.receipts.count == 3)
    book.grant(["1","2"])
    precondition(book.receipts["1"] == five[2], "a kept pack isn't granted again")
    check(true, "a pack shows five different cards and keeps two")

    // Build 40 showed four and kept one. A pack left open there keeps its four and gains a fifth.
    let four = Array(WeeklyPrizes.pools[3].prefix(4))
    let slot = "weekly.prizes.2." + "b40"
    store.set(["open": -1, "old": 7], forKey: slot)
    store.set(["open": four], forKey: slot + ".offers")
    let b40 = WeeklyPrizes(chat:"b40",defaults:store)
    let topped = b40.offer("open",pack:0)!
    precondition(Array(topped.prefix(4)) == four && topped.count == 5 && Card.deck[topped[4]].pack == 3)
    precondition(b40.receipts["old"] == 7 && b40.receipts["old#2"] == nil)
    check(true, "packs from build 40 carry over")
}

// One free pack per phone, in the first chat that shows the shelf, and never a week's key.
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let first = WeeklyPrizes(chat:"first",defaults:store), second = WeeklyPrizes(chat:"second",defaults:store)
    precondition(!WeeklyPrizes(chat:"",defaults:store).grantFreebie())
    precondition(first.grantFreebie() && !first.grantFreebie() && !second.grantFreebie())
    precondition(first.receipts == [WeeklyPrizes.freebieWeek:-1] && second.receipts.isEmpty)
    first.grant(["2026-W52"])
    let card = first.pull(WeeklyPrizes.freebieWeek, pack:1)!
    precondition(first.receipts[WeeklyPrizes.freebieWeek] == card[0] && first.receipts["2026-W52"] == -1)
    check(true, "one free pack per phone")
}

// Cards and scores stay with a chat when this person's own id changes, and older saves move over.
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName: suite)!
    defer { store.removePersistentDomain(forName: suite) }
    let me = UUID(), meAgain = UUID(), sam = UUID(), kim = UUID()
    let key = ClubStore.key(local: me, remote: [sam, kim])
    check(key == ClubStore.key(local: meAgain, remote: [kim, sam]), "a chat keeps its key when your own id changes")
    check(key != ClubStore.key(local: me, remote: [sam]) && ClubStore.key(local: me, remote: [sam]) != ClubStore.key(local: me, remote: [kim]), "different chats have different keys")

    let old = ClubStore.oldKey(local: me, remote: [sam, kim])
    let before = WeeklyPrizes(chat: old, defaults: store)
    before.grant(["2026-W52"])
    let pair = Array(before.offer("2026-W52", pack: 0)!.prefix(2))
    before.choose("2026-W52", pair)
    before.mark(pair[0])
    before.grant(["2026-W53"])
    let date = ISO8601DateFormatter().date(from: "2026-12-29T18:00:00Z")!
    let club = ClubStore(chatKey: old, defaults: store, now: { date })
    _ = club.add(club.load().club.result(for: { var s = GameState(game: .maptap, day: "December 29"); s.record(.init(id: "a", name: "Abs", score: 9)); s.record(.init(id: "b", name: "Sam", score: 5)); return s }(), expected: 2))
    WeeklyPrizes(chat: ClubStore.oldKey(local: me, remote: [sam]), defaults: store).grant(["other"])

    ClubStore.adoptOldKey(local: me, remote: [sam, kim], defaults: store)
    let after = WeeklyPrizes(chat: key, defaults: store)
    check(after.receipts == before.receipts && after.played == before.played && after.receipts["2026-W53"] == -1, "cards, plays and sealed packs move to the new key")
    let moved = ClubStore(chatKey: key, defaults: store, now: { date }).load().club
    check(moved.r.count == 1 && moved.standings.map(\.name) == club.load().club.standings.map(\.name), "the leaderboard moves too")
    after.grant(["2027-W01"])
    ClubStore.adoptOldKey(local: me, remote: [sam, kim], defaults: store)
    check(after.receipts["2027-W01"] == -1 && after.receipts["other"] == nil, "moving happens once and only for that chat")
}
exit(failed == 0 ? 0 : 1)

