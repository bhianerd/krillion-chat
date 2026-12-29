// Renders the app and iMessage icons from the mascot art in MessagesExtension/Art.swift.
// Run: scripts/make-icons.sh
import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@main
struct IconGen {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        let appIcon = args[1], stickerDir = args[2], previewDir = args.count > 3 ? args[3] : nil
        write(IconArt(width: 1024, height: 1024), width: 1024, height: 1024, to: appIcon)
        // iMessage icon set: name -> pixel size
        let sizes: [(String, Int, Int)] = [
            ("icon-ios-marketing-1024x1024@1x.png", 1024, 1024), ("icon-ios-marketing-1024x768@1x.png", 1024, 768),
            ("icon-ipad-29x29@2x.png", 58, 58), ("icon-ipad-67x50@2x.png", 134, 100), ("icon-ipad-74x55@2x.png", 148, 110),
            ("icon-iphone-29x29@2x.png", 58, 58), ("icon-iphone-29x29@3x.png", 87, 87),
            ("icon-iphone-60x45@2x.png", 120, 90), ("icon-iphone-60x45@3x.png", 180, 135),
            ("icon-universal-27x20@2x.png", 54, 40), ("icon-universal-27x20@3x.png", 81, 60),
            ("icon-universal-32x24@2x.png", 64, 48), ("icon-universal-32x24@3x.png", 96, 72),
        ]
        for (name, w, h) in sizes {
            // Draw big, then let ImageRenderer scale down so small icons stay smooth.
            let scale = max(1, 1024 / Double(max(w, h)))
            let art = IconArt(width: CGFloat(Double(w) * scale), height: CGFloat(Double(h) * scale))
            write(art, width: w, height: h, to: "\(stickerDir)/\(name)", renderScale: 1 / scale)
        }
        if let previewDir {
            for (name, state, expected) in sampleStates() {
                write(ScoreCard.CardView(state: state, expected: expected), width: 1200, height: 800,
                      to: "\(previewDir)/\(name).png", renderScale: 2)
            }
            // The newer games' editions are drawn in scripts/stickers-1.6.html, not here.
            for sticker in Sticker.allCases where sticker.edition.game == nil {
                let renderer = ImageRenderer(content: StickerView(sticker: sticker).environment(\.colorScheme, .light))
                renderer.scale = 2.04   // 408 px, see-through
                guard let image = renderer.cgImage,
                      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(previewDir)/../../MessagesExtension/Stickers/\(sticker.rawValue).png") as CFURL, UTType.png.identifier as CFString, 1, nil)
                else { fatalError("sticker failed: \(sticker)") }
                CGImageDestinationAddImage(dest, image, nil)
                CGImageDestinationFinalize(dest)
            }
            let today = Date(timeIntervalSince1970: 1_796_900_000)
            let mixed = Dictionary(uniqueKeysWithValues: [Stamp.whimsy, .avocado, .cooked, .lockedIn, .noCap, .glazing, .unc, .yolo, .onFleek, .rawr, .pumpkin].map { ($0, today) })
            write(VStack(spacing: 12) {
                StampBookTitle(count: mixed.count)
                HStack(alignment: .top, spacing: 16) {
                    ForEach(Stamp.Edition.allCases) { StampPage(edition: $0, earned: mixed, width: 362) }
                }
                Spacer(minLength: 0)
            }.padding(20).frame(width: 1158, height: 720).foregroundStyle(Palette.ink)
                .background(LinearGradient(colors: [Palette.cream, Palette.lilac], startPoint: .top, endPoint: .bottom)),
                  width: 2316, height: 1440, to: "\(previewDir)/../screens/v9-stamp-book.png", renderScale: 2)
            // The app uses Apple's sticker browser here; this grid stands in for it.
            write(HStack(spacing: 16) {
                ForEach(Stamp.Edition.allCases) { edition in
                    StickersPanel(edition: .constant(edition), earned: Set(mixed.keys), back: {}, openBook: {}) { stamps in
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                            ForEach(stamps) { StickerImage(stamp: $0).frame(width: 112, height: 112) }
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                    }
                    .frame(width: 390, height: 440).background(Palette.lilac, in: RoundedRectangle(cornerRadius: 16))
                }
            }.padding(16).background(.white),
                  width: 2468, height: 944, to: "\(previewDir)/../screens/v9-stickers-tab.png", renderScale: 2)
            var club = Club(w: "2026-12-07", a: ["Abs": [31, 52, 4], "Sam": [27, 54, 3], "Riya": [12, 40, 1]])
            club.add(.init(game: .maptap, day: "December 10", winners: ["Sam"], players: ["Sam", "Abs", "Riya"]))
            write(VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Text("🏆").font(.system(size: 44)).rotationEffect(.degrees(-8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Club Leaderboard").font(.system(size: 24, weight: .heavy, design: .rounded))
                        Text("All time · never resets").font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Palette.softInk)
                    }
                    Spacer()
                }
                HStack(spacing: 0) {
                    Text("This week").frame(maxWidth: .infinity)
                    Text("All time").bold().frame(maxWidth: .infinity).padding(.vertical, 6).background(.white, in: RoundedRectangle(cornerRadius: 7))
                }.font(.system(size: 13)).padding(2).background(Color.black.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
                AllTimeBoard(rows: club.allTime)
                Spacer(minLength: 0)
            }.padding(18).frame(width: 402, height: 380).foregroundStyle(Palette.ink).background(Palette.lilac),
                  width: 804, height: 760, to: "\(previewDir)/../screens/v8-all-time.png", renderScale: 2)
            write(StampUnlock(stamp: .cooked, size: 150).frame(width: 402, height: 400).background(Palette.lilac),
                  width: 804, height: 800, to: "\(previewDir)/../screens/v9-stamp-unlock.png", renderScale: 2)
            write(StickerSheet(stickers: [.avocado] + Stamp.Edition.millennial.stamps), width: 2224, height: 928, to: "\(previewDir)/../screens/v9-millennial.png", renderScale: 2)
            write(StickerSheet(stickers: [.whimsy] + Stamp.Edition.genZ.stamps), width: 2224, height: 928, to: "\(previewDir)/../screens/v9-stickers.png", renderScale: 2)
            func home(_ open: [Game], _ days: Int) -> some View {
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Text("Daily Doodle Club").font(.system(size: 28, weight: .heavy, design: .rounded))
                        Sparkle().fill(Palette.butter).frame(width: 14, height: 14)
                        Spacer()
                    }
                    ForEach(open) { GameCard(game: $0, expanded: true, highlighted: false, played: nil, score: nil) {} }
                    LockedTiles(games: Game.playable.filter { !open.contains($0) }, daysPlayed: days)
                    Spacer(minLength: 0)
                }
                .padding(18).frame(width: 402, height: 800).foregroundStyle(Palette.ink)
                .background(LinearGradient(colors: [Palette.cream, Palette.lilac], startPoint: .top, endPoint: .bottom))
            }
            write(HStack(spacing: 16) {
                home([.krillion, .maptap, .kabloom], 3)
                home([.krillion, .maptap, .kabloom, .popquiz], 7).overlay(Color.white.opacity(0.65)).overlay(GameUnlock(game: .popquiz, size: 140))
            }.padding(16).background(.white), width: 1704, height: 1664, to: "\(previewDir)/../screens/v12-home.png", renderScale: 2)
            func quiz(_ set: (QuizSession) -> Void) -> some View {
                // Each preview starts from a clean save instead of the last one's.
                let defaults = UserDefaults(suiteName: "icongen-quiz-preview")!
                defaults.removePersistentDomain(forName: "icongen-quiz-preview")
                let s = QuizSession(day: "2026-12-10", defaults: defaults)
                set(s)
                return PopQuizView(model: AppModel(), session: s).buttonStyle(.plain).frame(width: 402, height: 760).foregroundStyle(Palette.ink)
                    .background(LinearGradient(colors: Game.popquiz.wash, startPoint: .top, endPoint: .bottom))
            }
            func answered(_ s: QuizSession, upTo n: Int, wrong: [Int: Int] = [:]) {
                for i in 0..<n {
                    s.answers[i] = s.quiz.levels[i].problems.indices.map { QuizAnswer(given: "x", right: wrong[i] != $0, seconds: 6) }
                }
            }
            write(HStack(spacing: 16) {
                quiz { s in s.startLevel(extra: false) }
                quiz { s in answered(s, upTo: 2); s.streak = 6; s.levelIndex = 2; s.startLevel(extra: true) }
            }.padding(16).background(.white), width: 1704, height: 1584, to: "\(previewDir)/../screens/v12-pop-quiz-question.png", renderScale: 2)
            write(quiz { s in
                answered(s, upTo: s.quiz.levels.count, wrong: [2: 1, 4: 0])
                s.extraCredit[1] = true
                s.phase = .done
            }, width: 804, height: 1520, to: "\(previewDir)/../screens/v12-pop-quiz-report.png", renderScale: 2)
            let gAbs = GameState.Player(id: "a", name: "Abs", score: 4, marks: "🟨🟧🟥🟩", guesses: "Brazil|Portugal|Spain|Morocco")
            let gSam = GameState.Player(id: "b", name: "Sam", score: 6, marks: "⬜🟨🟨🟧🟥🟩", guesses: "Fiji|Japan|India|Egypt|Algeria|Morocco")
            let fAbs = GameState.Player(id: "a", name: "Abs", score: 7, marks: "🟥🟥🟥🟥🟥🟥", guesses: "Alien|—|Jaws|Heat|Up|Big")
            let fSam = GameState.Player(id: "b", name: "Sam", score: 3, marks: "🟥🟥🟩⬛⬛⬛", guesses: "Jaws|Titanic|The Truman Show")
            let cAbs = GameState.Player(id: "a", name: "Abs", score: 45, rounds: [5, 8, 32], marks: "🟩🟨🟥", guesses: "river~0|lake~3|stream~11|water~40|boat~310|rain~902")
            let cSam = GameState.Player(id: "b", name: "Sam", score: 1060, rounds: [2, 10, 48], marks: "🟩🟨🟥", guesses: "ocean~22|fish~130|tree~700|house~2100")
            write(HStack(alignment: .top, spacing: 16) {
                ForEach([GameState(game: .globle, day: "2026-12-10", players: [gAbs, gSam]), GameState(game: .framed, day: "#1735", players: [fAbs, fSam]), GameState(game: .contexto, day: "2026-12-10", players: [cAbs, cSam])], id: \.game) { g in
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            Mascot(game: g.game, size: 70)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(g.title).font(.system(size: 22, weight: .heavy, design: .rounded))
                                Text(g.winnerLine).font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Palette.softInk)
                            }
                            Spacer()
                        }
                        ForEach(Array(g.ranked.enumerated()), id: \.element.id) { i, p in
                            PlayerScoreRow(game: g, player: p, index: i, done: true, isWinner: g.winners.contains { $0.id == p.id }, isYou: p.id == "a", viewer: "a")
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(18).frame(width: 402, height: 440).foregroundStyle(Palette.ink)
                    .background(LinearGradient(colors: g.game.wash, startPoint: .top, endPoint: .bottom))
                }
            }.padding(16).background(.white), width: 2540, height: 944, to: "\(previewDir)/../screens/v10-scores.png", renderScale: 2)
            // App Store screenshots: the app's own views under a headline, at 6.9" iPhone and 13" iPad sizes.
            func shot<V: View>(_ name: String, _ headline: String, _ colors: [Color], @ViewBuilder _ content: () -> V) {
                let panel = content()
                for (device, w, h, px, zoom) in [("iphone", 440.0, 956.0, 3.0, 1.0), ("ipad", 1032.0, 1376.0, 2.0, 1.45)] {
                    write(VStack(spacing: 22) {
                        Text(headline).font(.system(size: 36, weight: .black, design: .rounded)).multilineTextAlignment(.center)
                            .lineLimit(2).minimumScaleFactor(0.7).frame(width: 402)
                        panel.frame(width: 402, height: 760, alignment: .top)
                            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).stroke(Palette.ink.opacity(0.75), lineWidth: 3))
                    }
                    .frame(width: 440, height: 940).scaleEffect(device == "ipad" ? zoom : 1)
                    .frame(width: w, height: h).foregroundStyle(Palette.ink)
                    .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)),
                          width: Int(w * px), height: Int(h * px), to: "\(previewDir)/../app-store/\(device)-\(name).png", renderScale: px)
                }
            }
            func scores(_ g: GameState, _ height: CGFloat) -> some View {
                VStack(spacing: 10) {
                    HStack(spacing: 12) {
                        Mascot(game: g.game, size: 60)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(g.title).font(.system(size: 22, weight: .heavy, design: .rounded))
                            Text(g.winnerLine).font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Palette.softInk)
                        }
                        Spacer()
                    }
                    ForEach(Array(g.ranked.enumerated()), id: \.element.id) { i, p in
                        PlayerScoreRow(game: g, player: p, index: i, done: true, isWinner: g.winners.contains { $0.id == p.id }, isYou: p.id == "a", viewer: "a")
                    }
                    Spacer(minLength: 0)
                }
                .padding(18).frame(width: 402, height: height)
                .background(LinearGradient(colors: g.game.wash, startPoint: .top, endPoint: .bottom))
            }
            let sMia = GameState.Player(id: "a", name: "Mia", score: 664, rounds: [85, 68, 65, 80, 47], marks: "💫🙂😐🤗😨", guesses: "Oslo~310|Lima~480|Rome~520|Cairo~150|Perth~990")
            let sSam = GameState.Player(id: "b", name: "Sam", score: 712, rounds: [92, 55, 71, 88, 53], marks: "🎯😐🙂🤩😬", guesses: "Oslo~140|Lima~810|Rome~395|Cairo~80|Perth~840")
            let sRob = GameState.Player(id: "c", name: "Robin", score: 389, rounds: [40, 81, 50, 20, 36], marks: "😬🤗😐😨😨", guesses: "Oslo~960|Lima~205|Rome~880|Cairo~990|Perth~970")
            let quizDone = GameState(game: .popquiz, day: "2026-12-10", players: [
                .init(id: "a", name: "Mia", score: 4000, guesses: "Paris~1|Jupiter~1|pass~0|1969~1|Blue whale~1"),
                .init(id: "b", name: "Sam", score: 3000, guesses: "Paris~1|Saturn~0|Seven~1|1969~1|Shark~0")])
            let mapDone = GameState(game: .maptap, day: "December 10", players: [sMia, sSam, sRob])
            func bubble(_ g: GameState, _ caption: String, _ sub: String, _ mine: Bool) -> some View {
                HStack {
                    if mine { Spacer(minLength: 0) }
                    VStack(alignment: .leading, spacing: 0) {
                        ScoreCard.CardView(state: g, expected: 3).scaleEffect(0.5).frame(width: 300, height: 200).clipped()
                        VStack(alignment: .leading, spacing: 1) {
                            Text(caption).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                            Text(sub).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                        }.padding(.horizontal, 12).padding(.vertical, 8).frame(width: 300, alignment: .leading).background(Color(white: 0.93))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    if !mine { Spacer(minLength: 0) }
                }
            }
            func chat(_ text: String, _ mine: Bool) -> some View {
                HStack {
                    if mine { Spacer(minLength: 0) }
                    Text(text).font(.system(size: 17)).foregroundStyle(mine ? .white : .black).padding(.horizontal, 14).padding(.vertical, 9)
                        .background(mine ? Color.blue : Color(white: 0.91), in: RoundedRectangle(cornerRadius: 18))
                    if !mine { Spacer(minLength: 0) }
                }
            }
            shot("1-home", "Daily games for\nyour group chat", [Palette.butter, Palette.blush]) { home([.krillion, .maptap, .kabloom], 3).frame(height: 760, alignment: .top) }
            shot("2-bubble", "Play. Send.\nBrag.", [Palette.sky, Palette.lavender]) {
                VStack(spacing: 14) {
                    chat("who hasn't done the map yet 👀", false)
                    bubble(GameState(game: .maptap, day: "December 10", players: [sMia]), "MapTap · December 10 · 1 of 3 played", "Haven't played? Tap to take your turn", true)
                    chat("ok fine, my turn", false)
                    bubble(mapDone, mapDone.winnerLine, "Tap to see everyone's scores", false)
                    chat("rematch tomorrow", true)
                    Spacer(minLength: 0)
                }.padding(16).padding(.top, 12).frame(width: 402, height: 760).background(.white)
            }
            shot("3-scores", "See every guess,\nside by side", [Palette.mint, Palette.sky]) { VStack(spacing: 0) { scores(mapDone, 450); scores(quizDone, 310) } }
            shot("4-stamps", "Collect very\nsilly stamps", [Palette.lavender, Palette.peach]) {
                VStack(spacing: 10) {
                    StampBookTitle(count: mixed.count)
                    StampPage(edition: .genZ, earned: mixed, width: 366)
                    Spacer(minLength: 0)
                }.padding(18).frame(width: 402, height: 760).background(LinearGradient(colors: [Palette.cream, Palette.lilac], startPoint: .top, endPoint: .bottom))
            }
            shot("5-pop-quiz", "Pop Quiz: from\nKindergarten to PhD", [Palette.blush, Palette.butter]) {
                quiz { s in answered(s, upTo: s.quiz.levels.count, wrong: [2: 1, 4: 0]); s.extraCredit[1] = true; s.phase = .done }
            }
            for (name, state, expected) in scoresScreens() {
                let tall = state.players.contains { Guesses.decode($0.guesses).contains { !$0.tries.isEmpty } }
                write(ScoresPreview(state: state, expected: expected, height: tall ? 660 : 520), width: 804, height: tall ? 1320 : 1040,
                      to: "\(previewDir)/../screens/\(name).png", renderScale: 2)
            }
        }
    }

    /// The scores screen (header + the app's own PlayerScoreRow), for docs/screens.
    struct ScoresPreview: View {
        let state: GameState
        let expected: Int
        var height: CGFloat = 520
        var body: some View {
            let waiting = state.waitingCount(expected: expected)
            let done = waiting == 0
            let winners = Set(state.winners.map(\.id))
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Mascot(game: state.game, size: 64)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.title).font(.system(size: 22, weight: .heavy, design: .rounded))
                        Text(done ? state.winnerLine : "Waiting for \(waiting) more…")
                            .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Palette.softInk)
                    }
                    Spacer()
                }
                ForEach(Array(state.ranked.enumerated()), id: \.element.id) { i, p in
                    PlayerScoreRow(game: state, player: p, index: i, done: done, isWinner: winners.contains(p.id), isYou: p.id == "a", viewer: "a")
                }
                ForEach(0..<waiting, id: \.self) { _ in
                    HStack { Text("💬  waiting…").font(.system(size: 17, weight: .bold, design: .rounded)).foregroundStyle(Palette.softInk); Spacer() }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(DoodleCard(fill: .white.opacity(0.35), seed: 9, corner: 18))
                }
                if !done, state.players.contains(where: { $0.guesses != nil }) {
                    Text("🤫 Guesses are revealed once everyone has played")
                        .font(.system(size: 12, weight: .medium, design: .rounded)).foregroundStyle(Palette.softInk)
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(width: 402, height: height)
            .background(LinearGradient(colors: state.game.wash, startPoint: .top, endPoint: .bottom))
            .foregroundStyle(Palette.ink)
        }
    }

    static func scoresScreens() -> [(String, GameState, Int)] {
        let abs = GameState.Player(id: "a", name: "Abs", score: 255, marks: "🫧🐟🦑🫧🤡🐟🌟",
                                   guesses: "Dolphin~10|Mars~30|Haiku~60|Pizza~10|Violin~15|Paris~30|Mango~100")
        let sam = GameState.Player(id: "b", name: "Sam", score: 315, marks: "🐟🦑⬛🏮🫧🌟🐟",
                                   guesses: "Penguin~30|Saturn~60|—~0|Lasagna~85|Tuba~10|Oslo~100|Kiwi~30")
        let tAbs = GameState.Player(id: "a", name: "Abs", score: 225, marks: "🫧🐟🦑🫧🤡⬛🌟",
                                    guesses: "Dolphin~10|Mars~30|Saturn~60~Whale~Shark|Pizza~10|Violin~15|unicorn~0~dragon|Mango~100")
        let tSam = GameState.Player(id: "b", name: "Sam", score: 315, marks: "🐟🦑⬛🏮🫧🌟🐟",
                                    guesses: "Penguin~30|Saturn~60~Pluto|blorp~0|Lasagna~85|Tuba~10|Oslo~100|Kiwi~30")
        let mAbs = GameState.Player(id: "a", name: "Abs", score: 664, rounds: [85, 68, 65, 80, 47], marks: "💫🙂😐🤗😨",
                                    guesses: "Reykjavik~610|Nairobi~480|Lima~2210|Osaka~150|Perth~3900")
        let mSam = GameState.Player(id: "b", name: "Sam", score: 712, rounds: [92, 55, 71, 88, 60], marks: "🎯😐🙂🤩😬",
                                    guesses: "Reykjavik~340|Nairobi~1210|Lima~95|Osaka~0|Perth~2400")
        return [
            ("v6-krillion-tries", GameState(game: .krillion, day: "#147", players: [tAbs, tSam]), 2),
            ("v5-krillion-hidden", GameState(game: .krillion, day: "#147", players: [abs]), 2),
            ("v5-krillion-answers", GameState(game: .krillion, day: "#147", players: [abs, sam]), 2),
            ("v5-maptap-answers", GameState(game: .maptap, day: "December 9", players: [mAbs, mSam]), 2),
        ]
    }

    static func sampleStates() -> [(String, GameState, Int)] {
        let abs = GameState.Player(id: "a", name: "Abs", score: 664, rounds: [85, 68, 65, 80, 47], marks: "💫🙂😐🤗😨")
        let sam = GameState.Player(id: "b", name: "Sam", score: 712, rounds: [92, 55, 71, 88, 60], marks: "🎯😐🙂🤩😬")
        return [
            ("v3-maptap-waiting", GameState(game: .maptap, day: "December 8", players: [abs]), 2),
            ("v3-maptap-done", GameState(game: .maptap, day: "December 8", players: [abs, sam]), 2),
            ("v4-maptap-done-club", {
                var s = GameState(game: .maptap, day: "December 9", players: [sam, abs])
                var club = Club(w: "2026-12-07")
                for (g, d, w) in [(Game.maptap, "December 8", "Sam"), (.krillion, "#146", "Abs"), (.kabloom, "2026-12-08", "Sam"), (.maptap, "December 9", "Sam")] {
                    club.add(.init(game: g, day: d, winners: [w], players: ["Sam", "Abs"]))
                }
                s.club = club
                return s
            }(), 2),
            ("v5-krillion-card", GameState(game: .krillion, day: "#146", players: [
                GameState.Player(id: "a", name: "Abs", score: 255, marks: "🫧🐟🦑🫧🤡🐟🌟"),
                GameState.Player(id: "b", name: "Sam", score: 315, marks: "🐟🦑⬛🏮🫧🌟🐟")]), 2),
            ("v3-kabloom-done", GameState(game: .kabloom, day: "2026-12-08", players: [GameState.Player(id: "a", name: "Abs", score: 5, marks: "✅✅❌✅✅❌✅", outOf: 7), GameState.Player(id: "b", name: "Sam", score: 6, marks: "✅✅✅✅❌✅✅", outOf: 7), GameState.Player(id: "c", name: "Riya", score: 6, marks: "✅❌✅✅✅✅✅", outOf: 7)]), 3),
        ]
    }

    @MainActor
    static func write<V: View>(_ view: V, width: Int, height: Int, to path: String, renderScale: Double = 1) {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
        renderer.scale = renderScale
        guard let src = renderer.cgImage else { fatalError("render failed: \(path)") }
        // Flatten onto an opaque bitmap: App Store icons must have no alpha channel.
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.interpolationQuality = .high
        ctx.setFillColor(CGColor(red: 1, green: 0.95, blue: 0.97, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.draw(src, in: CGRect(x: 0, y: 0, width: width, height: height))
        let out = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, out, nil)
        CGImageDestinationFinalize(dest)
    }
}
