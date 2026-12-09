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
        private var done: Bool { waiting == 0 }
        private var rows: [GameState.Player] { done ? state.ranked : state.players }

        private func font(_ size: CGFloat, _ weight: Font.Weight) -> Font { .system(size: size, weight: weight, design: .rounded) }

        var body: some View {
            let winners = Set(state.winners.map(\.id))
            let shownWaiting = max(0, min(waiting, 5 - min(rows.count, 5)))
            ZStack {
                LinearGradient(colors: state.game.wash, startPoint: .topLeading, endPoint: .bottomTrailing)
                FloatingBits(phase: Double(state.players.count) * 7, count: 12)
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 6) {
                        Mascot(game: state.game, size: 170)
                        Text(state.game.name).font(font(30, .heavy))
                        Text(state.title.replacingOccurrences(of: state.game.name, with: "").trimmingCharacters(in: CharacterSet(charactersIn: " ·")))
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
                                Text(player.name).lineLimit(1)
                                Spacer(minLength: 6)
                                Text(done ? state.game.format(player.score) : "• • •")
                                    .foregroundStyle(done ? Palette.ink : Palette.softInk)
                            }
                            .font(font(26, .heavy))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(DoodleCard(fill: .white.opacity(done && winners.contains(player.id) ? 0.95 : 0.75),
                                                   seed: Double(index) * 1.7, corner: 20))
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
                            Text("Daily Doodle Club").font(font(18, .bold)).foregroundStyle(Palette.softInk)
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
