import SwiftUI

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

/// A mascot that gently bobs and wiggles.
struct BouncyMascot: View {
    var game: Game
    var size: CGFloat
    @State private var up = false

    var body: some View {
        Mascot(game: game, size: size)
            .offset(y: up ? -size * 0.06 : size * 0.02)
            .rotationEffect(.degrees(up ? -3 : 3))
            .scaleEffect(x: up ? 0.98 : 1.03, y: up ? 1.03 : 0.98, anchor: .bottom)
            .onAppear {
                let delay = Double(Game.allCases.firstIndex(of: game) ?? 0) * 0.25
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true).delay(delay)) { up = true }
            }
    }
}

struct GameCard: View {
    var game: Game
    var expanded: Bool
    var highlighted: Bool
    /// Today's game when you've already played it, and your score in it.
    var played: GameState?
    var score: String?
    /// Friends who already played today's game, when you haven't.
    var others: [String] = []
    var action: () -> Void

    private var othersLine: String? { others.isEmpty ? nil : "✓ \(GameState.nameList(others, limit: 3)) played" }

    var body: some View {
        Button(action: action) {
            Group {
                if expanded {
                    HStack(spacing: 16) {
                        BouncyMascot(game: game, size: 86)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(game.name).font(rounded(24, .heavy))
                            Text(score.map { "You already played today's \(game.name): \($0)" } ?? othersLine.map { "\($0). Your turn!" } ?? game.tagline)
                                .font(rounded(15, .medium)).foregroundStyle(Palette.softInk)
                                .multilineTextAlignment(.leading)
                            if played != nil { Text("Open today's game").font(rounded(13, .heavy)) }
                        }
                        Spacer()
                        Image(systemName: played == nil ? "play.circle.fill" : "checkmark.circle.fill").font(.system(size: 34)).foregroundStyle(Palette.ink.opacity(0.75))
                    }
                    .padding(.horizontal, 18).padding(.vertical, 12)
                } else {
                    VStack(spacing: 2) {
                        BouncyMascot(game: game, size: 64)
                        Text(game.name).font(rounded(16, .heavy)).lineLimit(1).minimumScaleFactor(0.8)
                        Text(score.map { "Played: \($0)" } ?? othersLine ?? game.tagline).font(rounded(11, .medium)).foregroundStyle(Palette.softInk)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .padding(.vertical, 10).padding(.horizontal, 6)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(
                DoodleCard(fill: .white.opacity(0.0), seed: Double(game.hashValue % 7))
                    .background(LinearGradient(colors: game.wash, startPoint: .top, endPoint: .bottom),
                                in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            )
            .overlay(alignment: .topTrailing) {
                if highlighted {
                    Text("your turn!")
                        .font(rounded(10, .heavy))
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Palette.butter, in: Capsule())
                        .overlay(Capsule().stroke(Palette.ink.opacity(0.5), lineWidth: 1.2))
                        .rotationEffect(.degrees(8))
                        .offset(x: 4, y: -6)
                }
            }
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel(played == nil ? "Play \(game.name)" : "Open today's \(game.name)")
    }
}

/// A game that isn't open yet: a pencil sketch, and how many days to go.
struct LockedTile: View {
    let game: Game
    let days: Int

    var body: some View {
        VStack(spacing: 2) {
            Mascot(game: game, size: 56).saturation(0).opacity(0.3)
            Text(game.name).font(rounded(16, .heavy)).lineLimit(1).minimumScaleFactor(0.8)
            Text("🔒 \(days) more day\(days == 1 ? "" : "s")\nto unlock").font(rounded(11, .medium)).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Palette.softInk)
        .padding(.vertical, 8).padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(WobblyRect(corner: 22, seed: Double(days % 5)).stroke(Palette.ink.opacity(0.4), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [5, 5])))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(game.name), locked. Play on \(days) more day\(days == 1 ? "" : "s") to unlock.")
    }
}

/// The locked games side by side: up to three in a row, four as two rows.
struct LockedTiles: View {
    let games: [Game]
    let daysPlayed: Int

    var body: some View {
        let perRow = games.count > 3 ? 2 : 3
        VStack(spacing: 10) {
            ForEach(Array(stride(from: 0, to: games.count, by: perRow)), id: \.self) { start in
                HStack(spacing: 10) {
                    ForEach(games[start..<min(start + perRow, games.count)]) { LockedTile(game: $0, days: $0.unlockDays - daysPlayed) }
                }
            }
        }
    }
}

/// The moment a new game opens: its mascot lands on a stamp.
struct GameUnlock: View {
    let game: Game
    var landed = true
    var size: CGFloat = 130

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                InkSplotch().fill(game.tint.opacity(0.8))
                    .frame(width: size * 1.75, height: size * 1.75)
                    .scaleEffect(landed ? 1 : 0.2).opacity(landed ? 1 : 0)
                ZStack {
                    PerforatedRect().fill(.white).shadow(color: Palette.ink.opacity(0.25), radius: 2, x: 1, y: 2)
                    RoundedRectangle(cornerRadius: 4).fill(LinearGradient(colors: game.wash, startPoint: .top, endPoint: .bottom)).padding(size * 0.07)
                    VStack(spacing: 2) {
                        Mascot(game: game, size: size * 0.7)
                        Text(game.name).font(rounded(size * 0.13, .heavy)).foregroundStyle(Palette.ink)
                    }
                }
                .frame(width: size, height: size * StampView.aspect)
                .rotationEffect(.degrees(landed ? -6 : 14))
                .scaleEffect(landed ? 1 : 2.4).opacity(landed ? 1 : 0)
            }
            .frame(height: size * 1.5)
            Text("New game: \(game.name)!").font(rounded(17, .heavy)).foregroundStyle(Palette.ink)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(DoodleCard(fill: Palette.butter, seed: 5, corner: 18))
                .opacity(landed ? 1 : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("New game unlocked: \(game.name)")
    }
}

struct SquishStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(x: configuration.isPressed ? 1.04 : 1, y: configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.45), value: configuration.isPressed)
    }
}
