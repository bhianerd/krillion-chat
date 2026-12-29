import SwiftUI
import UIKit

/// The picture inside the chat bubble. Scores stay hidden until everyone has played,
/// so nobody knows the number to beat; then the winner gets a crown.
enum ScoreCard {
    @MainActor
    static func image(state: GameState, expected: Int) -> UIImage? {
        let renderer = ImageRenderer(content: CardView(state: state, expected: expected))
        renderer.scale = 2
        return renderer.uiImage
    }

    struct CardView: View {
        let state: GameState
        let expected: Int

        private var waiting: Int { state.waitingCount(expected: expected) }
        private var done: Bool { state.isFinished(expected: expected) }
        private var rows: [GameState.Player] { done ? state.ranked : state.players }
        /// Whoever missed the day, last, with a 0.
        private var missed: [String] { state.missedNames(expected: expected, club: state.club) }

        private func font(_ size: CGFloat, _ weight: Font.Weight) -> Font { .system(size: size, weight: weight, design: .rounded) }

        var body: some View {
            let winners = Set(state.winners.map(\.id))
            let shownMissed = Array(missed.prefix(max(0, 5 - min(rows.count, 5))))
            let shownWaiting = done ? 0 : max(0, min(waiting, 5 - min(rows.count, 5)))
            ZStack {
                LinearGradient(colors: state.game.wash, startPoint: .topLeading, endPoint: .bottomTrailing)
                FloatingBits(phase: Double(state.players.count) * 7, count: 12)
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 6) {
                        Mascot(game: state.game, size: 170)
                        Text(state.name).font(font(30, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(state.title.replacingOccurrences(of: state.name, with: "").trimmingCharacters(in: CharacterSet(charactersIn: " ·")))
                            .font(font(22, .bold)).foregroundStyle(Palette.softInk)
                    }
                    .frame(width: 190)
                    .padding(.top, 18)

                    VStack(alignment: .leading, spacing: 9) {
                        ForEach(Array(rows.prefix(5).enumerated()), id: \.element.id) { index, player in
                            HStack(spacing: 10) {
                                Group {
                                    if done && winners.contains(player.id) {
                                        Image(systemName: "crown.fill").foregroundStyle(Palette.butter)
                                            .shadow(color: Palette.ink.opacity(0.4), radius: 0, x: 1.5, y: 1.5)
                                    } else if done {
                                        Text("\(index + 1)").foregroundStyle(Palette.softInk)
                                    } else {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.mint)
                                    }
                                }
                                .frame(width: 32)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(player.name).lineLimit(1)
                                    // Each round's emoji, only once everyone has played.
                                    if done, rows.count <= 3, !player.markList.isEmpty {
                                        RoundChips(player: player, best: state.bestPerRound, size: 15, showScores: false)
                                    }
                                }
                                Spacer(minLength: 6)
                                Text(done ? state.format(player.score, outOf: player.outOf) : "• • •")
                                    .foregroundStyle(done ? Palette.ink : Palette.softInk)
                            }
                            .font(font(26, .heavy))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(DoodleCard(fill: .white.opacity(done && winners.contains(player.id) ? 0.95 : 0.75),
                                                   seed: Double(index) * 1.7, corner: 20))
                        }
                        ForEach(Array(shownMissed.enumerated()), id: \.offset) { i, name in
                            HStack(spacing: 10) {
                                Text("\(rows.count + i + 1)").foregroundStyle(Palette.softInk).frame(width: 32)
                                Text(name).lineLimit(1).foregroundStyle(Palette.softInk)
                                Spacer(minLength: 6)
                                Text(state.higherIsBetter ? "0" : "—").foregroundStyle(Palette.softInk)
                            }
                            .font(font(24, .bold))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(DoodleCard(fill: .white.opacity(0.35), stroke: Palette.ink.opacity(0.3), seed: Double(i) + 13, corner: 20))
                        }
                        ForEach(0..<shownWaiting, id: \.self) { i in
                            HStack(spacing: 10) {
                                Image(systemName: "bubble.left.fill").foregroundStyle(.white)
                                    .shadow(color: Palette.ink.opacity(0.3), radius: 0, x: 1.5, y: 1.5)
                                    .frame(width: 32)
                                Text("waiting…").foregroundStyle(Palette.softInk)
                                Spacer()
                            }
                            .font(font(24, .bold))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(DoodleCard(fill: .white.opacity(0.35), stroke: Palette.ink.opacity(0.3), seed: Double(i) + 9, corner: 20))
                        }
                        Spacer(minLength: 0)
                        HStack(spacing: 6) {
                            Sparkle().fill(Palette.butter).frame(width: 16, height: 16)
                            if done, let headline = state.club?.headline {
                                Text("🏆 \(headline)").font(font(18, .bold)).foregroundStyle(Palette.softInk)
                                    .lineLimit(1).minimumScaleFactor(0.6)
                            } else {
                                Text("Daily Doodle Club").font(font(18, .bold)).foregroundStyle(Palette.softInk)
                            }
                        }
                    }
                    .padding(.top, 22)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
            }
            .foregroundStyle(Palette.ink)
            .frame(width: 600, height: 400)
            .environment(\.colorScheme, .light)
        }
    }
}

/// One player's rounds: "85💫 68🙂 …" for MapTap, or just the emoji row (Krillion squares, Kabloom marks).
/// With numbered rounds, the best score of each round across players gets a butter highlight.
struct RoundChips: View {
    let player: GameState.Player
    let best: [Int]
    var size: CGFloat = 13
    var showScores = true

    var body: some View {
        let marks = player.markList
        let rounds = player.rounds ?? []
        let count = max(marks.count, rounds.count)
        HStack(spacing: size * 0.25) {
            ForEach(0..<count, id: \.self) { i in
                let score = i < rounds.count ? rounds[i] : nil
                let top = score != nil && i < best.count && score == best[i]
                HStack(spacing: 0) {
                    if showScores, let score { Text("\(score)").font(.system(size: size, weight: .bold, design: .rounded)) }
                    if i < marks.count { Text(marks[i]).font(.system(size: size)) }
                }
                .padding(.horizontal, showScores ? size * 0.25 : 0)
                .padding(.vertical, showScores ? 1 : 0)
                .background {
                    if top && showScores {
                        Capsule().fill(Palette.butter.opacity(0.85))
                            .overlay(Capsule().stroke(Palette.ink.opacity(0.4), lineWidth: 1))
                    }
                }
            }
        }
        .foregroundStyle(Palette.ink)
        .accessibilityLabel("Rounds: " + (0..<count).map { i in
            [i < rounds.count ? "\(rounds[i])" : nil, i < marks.count ? marks[i] : nil].compactMap { $0 }.joined(separator: " ")
        }.joined(separator: ", "))
    }
}

/// One player's line on the scores screen: place or crown, name, round chips, score, and
/// their guesses. Only players who have played see this screen, so the guesses show straight away.
struct PlayerScoreRow: View {
    let game: GameState
    let player: GameState.Player
    let index: Int
    let done: Bool
    let isWinner: Bool
    let isYou: Bool
    /// Who is looking at the scores.
    let viewer: String

    private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    var body: some View {
        HStack(spacing: 8) {
            Group {
                if done && isWinner {
                    Image(systemName: "crown.fill").foregroundStyle(Palette.butter)
                        .shadow(color: Palette.ink.opacity(0.3), radius: 0, x: 1, y: 1)
                } else {
                    Text("\(index + 1)").font(rounded(15, .heavy)).foregroundStyle(Palette.softInk)
                }
            }
            .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text((isYou ? "\(player.name) (you)" : player.name) + (player.stamps.map { " " + $0.drop(while: \.isASCII) } ?? ""))
                    .font(rounded(17, .bold)).lineLimit(1)
                // This screen only opens once you've played, so everyone's guesses are safe to show here.
                // Friends who haven't played only ever see the bubble, which keeps them hidden.
                let guesses = game.canSeeGuesses(viewer) ? Guesses.decode(player.guesses) : []
                if game.game == .popquiz {
                    // The report card letters, then every answer once it's safe to show.
                    RoundChips(player: player, best: [], size: 15, showScores: false)
                    if !guesses.isEmpty { GuessChips(game: game, player: player, guesses: guesses) }
                } else if !guesses.isEmpty {
                    // Each round's own emoji next to what was guessed in it.
                    GuessChips(game: game, player: player, guesses: guesses)
                } else if !player.markList.isEmpty || player.rounds != nil {
                    RoundChips(player: player, best: game.players.count > 1 ? game.bestPerRound : [])
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                if game.missingGuesses.contains(where: { $0.id == player.id }) {
                    // Their phone didn't send any answers, so say why instead of leaving a gap.
                    Text(isYou ? "Your guesses didn't come through" : "Guesses didn't come through. Their app may need updating")
                        .font(rounded(11, .medium)).foregroundStyle(Palette.softInk)
                        .lineLimit(2)
                }
            }
            Spacer()
            Text(game.format(player.score, outOf: player.outOf)).font(rounded(17, .heavy))
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(DoodleCard(fill: .white.opacity(0.75), seed: Double(index), corner: 18))
    }
}

/// Someone who didn't play before the day was over: last place, scored as 0.
struct MissedRow: View {
    let game: GameState
    let name: String
    let index: Int

    var body: some View {
        HStack(spacing: 8) {
            Text("\(index + 1)").font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(Palette.softInk)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 17, weight: .bold, design: .rounded)).lineLimit(1)
                Text("Didn't play in time").font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Palette.softInk)
            }
            Spacer()
            Text(game.higherIsBetter ? "0" : "—").font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.softInk)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(DoodleCard(fill: .white.opacity(0.4), stroke: Palette.ink.opacity(0.3), seed: Double(index), corner: 18))
        .accessibilityLabel("\(name) didn't play, last place")
    }
}

/// Round by round once everyone has played: the round's emoji (and MapTap points), then the guess.
/// "🫧 Dolphin +10", "85💫 Reykjavik 610 km". The best MapTap round gets the butter highlight.
struct GuessChips: View {
    let game: GameState
    let player: GameState.Player
    let guesses: [Guesses.Guess]

    var body: some View {
        // Contexto's words come closest first, so each gets its own colour.
        let words = game.game == .contexto
        let marks = words ? guesses.map { ($0.km ?? 9999) < 300 ? "🟩" : ($0.km ?? 9999) < 1500 ? "🟨" : "🟥" } : game.game == .popquiz ? [] : player.markList
        let rounds = words || game.game == .popquiz ? [] : player.rounds ?? []
        let best = game.players.count > 1 ? game.bestPerRound : []
        // Wrong tries need the whole line.
        let columns = guesses.contains { !$0.tries.isEmpty } ? 1 : 2
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4, alignment: .leading), count: columns), alignment: .leading, spacing: 4) {
            ForEach(0..<guesses.count, id: \.self) { i in
                let g = guesses[i]
                let isBest = i < rounds.count && i < best.count && rounds[i] == best[i]
                HStack(spacing: 3) {
                    if i < rounds.count {
                        Text("\(rounds[i])").font(.system(size: 12, weight: .heavy, design: .rounded))
                    }
                    if i < marks.count { Text(marks[i]).font(.system(size: 13)) }
                    (tried(g) + Text(detail(g))).font(.system(size: 11, weight: .semibold, design: .rounded))
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
                .padding(.horizontal, 6).padding(.vertical, 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Capsule().fill(isBest ? Palette.butter.opacity(0.8) : Palette.ink.opacity(0.06)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(guesses.map { Guesses.label($0, game: game.game) }.joined(separator: ", "))
    }

    /// Crossed-out wrong tries. A missed round's last answer was wrong too.
    private func tried(_ g: Guesses.Guess) -> Text {
        var wrong = g.tries
        if game.game == .krillion, g.km == 0, g.place != "—" { wrong.append(g.place) }
        return wrong.reduce(Text("")) { $0 + Text($1).strikethrough().foregroundColor(Palette.ink.opacity(0.5)) + Text("  ") }
    }

    private func detail(_ g: Guesses.Guess) -> String {
        guard let n = g.km else { return g.place }
        switch game.game {
        case .krillion: return n == 0 ? "missed" : "\(g.place) +\(n)"
        case .contexto: return n == 0 ? "\(g.place) ✓" : "\(g.place) #\(n + 1)"
        case .kabloom: return n < 0 ? (g.place == "—" ? "time ran out" : "\(g.place) ✗") : "\(g.place) · \(Guesses.short(n))"
        case .popquiz: return g.place == "pass" ? "🎟️ pass" : n == 1 ? "✓ \(g.place)" : "✗ \(g.place)"
        default: return n == 0 ? "\(g.place) spot on" : "\(g.place) \(n.formatted()) km"
        }
    }
}

/// A thin strip over a game: who in the chat has played today's round so far (names only, scores stay hidden).
/// When this phone hasn't seen anyone's bubble yet, it says how to land in the same game as a friend.
struct PlayedSoFar: View {
    let game: Game
    /// Today's game as far as this phone knows, if anyone has played.
    let state: GameState?
    let chatSize: Int
    let me: String

    private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    var body: some View {
        let players = state?.players ?? []
        let waiting = state.map { $0.waitingCount(expected: max(chatSize, $0.players.count)) } ?? 0
        Group {
            if players.isEmpty {
                Text("No scores have reached this phone yet. If a friend already played, tap their bubble in the chat so you're in the same game.")
                    .font(rounded(11, .medium)).foregroundStyle(Palette.softInk)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        Text("Played so far").font(rounded(11, .heavy)).foregroundStyle(Palette.softInk)
                        ForEach(players) { p in
                            HStack(spacing: 3) {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.mint)
                                Text(p.id == me ? "\(p.name) (you)" : p.name).lineLimit(1)
                            }
                            .font(rounded(12, .bold))
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Capsule().fill(.white.opacity(0.8)))
                            .overlay(Capsule().stroke(Palette.ink.opacity(0.25), lineWidth: 1))
                        }
                        if waiting > 0 {
                            Text("· \(waiting) to go").font(rounded(11, .bold)).foregroundStyle(Palette.softInk)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 12).padding(.vertical, 5)
        .background(game.tint.opacity(0.25))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(players.isEmpty ? "No scores have reached this phone yet"
                            : "Played so far: \(GameState.nameList(players.map(\.name), limit: 20))" + (waiting > 0 ? ", \(waiting) to go" : ""))
        .accessibilityIdentifier("playedSoFar")
    }
}
