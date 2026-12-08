import SwiftUI
import UIKit

private let glow = Color(red: 0.36, green: 0.89, blue: 0.95)
private let gold = Color(red: 1.0, green: 0.80, blue: 0.28)

/// The picture inside the chat bubble. Scores stay hidden until everyone has played,
/// so nobody knows the number to beat.
enum ScoreCard {
    @MainActor
    static func image(state: GameState, expected: Int) -> UIImage? {
        let renderer = ImageRenderer(content: CardView(state: state, expected: expected))
        renderer.scale = 2
        return renderer.uiImage
    }

    private struct CardView: View {
        let state: GameState
        let expected: Int

        private var done: Bool { state.waitingCount(expected: expected) == 0 }
        private var rows: [GameState.Player] { done ? state.ranked : state.players }

        var body: some View {
            ZStack {
                LinearGradient(colors: [Color(red: 0.05, green: 0.20, blue: 0.36), Color(red: 0.01, green: 0.04, blue: 0.10)],
                               startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 12) {
                    Text(state.title.uppercased())
                        .font(.system(size: 28, weight: .heavy, design: .monospaced))
                        .foregroundStyle(glow)
                    ForEach(Array(rows.prefix(6).enumerated()), id: \.element.id) { index, player in
                        HStack {
                            Text(done ? (index == 0 ? "🏆" : "\(index + 1).") : "✓")
                                .frame(width: 44, alignment: .leading)
                            Text(player.name).lineLimit(1)
                            Spacer()
                            Text(done ? "\(player.meters.formatted()) m" : "🫧 hidden")
                                .foregroundStyle(done && index == 0 ? gold : .white.opacity(0.8))
                        }
                        .font(.system(size: 26, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                    }
                    Spacer(minLength: 0)
                    Text(done ? "everyone has surfaced" : "waiting for \(state.waitingCount(expected: expected)) more diver\(state.waitingCount(expected: expected) == 1 ? "" : "s")…")
                        .font(.system(size: 22, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .padding(28)
            }
            .frame(width: 600, height: 400)
        }
    }
}
