import SwiftUI
import UIKit

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

/// Two globe mascots squaring up, one each side of a doodled ⚔️.
struct VersusMascots: View {
    var size: CGFloat
    var leftMood: MascotMood = .focused
    var rightMood: MascotMood = .smug

    var body: some View {
        HStack(spacing: -size * 0.12) {
            Mascot(game: .maptap, size: size).environment(\.mascotMood, leftMood)
            Text("⚔️").font(.system(size: size * 0.42)).offset(y: size * 0.1).zIndex(1)
            Mascot(game: .maptap, size: size).environment(\.mascotMood, rightMood)
                .scaleEffect(x: -1, y: 1)
        }
    }
}

/// Versus colours: MapTap's sky with a sunset edge, so it reads as MapTap but not the daily.
enum VersusLook {
    static let wash = [Color(red: 0.86, green: 0.93, blue: 1.00), Color(red: 1.00, green: 0.88, blue: 0.84)]
    static let tint = Color(red: 0.98, green: 0.70, blue: 0.62)
}

// MARK: - Bubble picture

/// The picture inside a Versus bubble. Like the daily games, nobody sees a score until both have played.
enum VersusCard {
    @MainActor
    static func image(match: VersusMatch) -> UIImage? {
        let renderer = ImageRenderer(content: CardView(match: match))
        renderer.scale = 2
        return renderer.uiImage
    }

    struct CardView: View {
        let match: VersusMatch

        var body: some View {
            let done = match.isFinished
            let winner = match.winnerID
            ZStack {
                LinearGradient(colors: VersusLook.wash, startPoint: .topLeading, endPoint: .bottomTrailing)
                FloatingBits(phase: Double(match.sides.count) * 5, count: 12)
                VStack(spacing: 10) {
                    HStack(spacing: 14) {
                        VersusMascots(size: 120, leftMood: done ? .happy : .focused, rightMood: done ? .dizzy : .smug)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("MapTap").font(rounded(28, .heavy))
                            Text("Versus").font(rounded(40, .heavy))
                        }
                        Spacer(minLength: 0)
                    }
                    HStack(spacing: 12) {
                        ForEach(0..<2, id: \.self) { i in
                            let side = i < match.sides.count ? match.sides[i] : nil
                            SideTile(side: side, done: done, crowned: side != nil && side?.id == winner, seed: Double(i) * 3)
                        }
                    }
                    HStack(spacing: 6) {
                        Sparkle().fill(Palette.butter).frame(width: 16, height: 16)
                        Text(winner == VersusMatch.draw ? "A draw!" : "Daily Doodle Club")
                            .font(rounded(18, .bold)).foregroundStyle(Palette.softInk)
                    }
                }
                .padding(.horizontal, 24).padding(.vertical, 16)
            }
            .foregroundStyle(Palette.ink)
            .frame(width: 600, height: 400)
            .environment(\.colorScheme, .light)
        }
    }

    private struct SideTile: View {
        let side: VersusMatch.Side?
        let done: Bool
        let crowned: Bool
        let seed: Double

        var body: some View {
            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    if crowned {
                        Image(systemName: "crown.fill").foregroundStyle(Palette.butter)
                            .shadow(color: Palette.ink.opacity(0.4), radius: 0, x: 1.5, y: 1.5)
                    }
                    Text(side?.name ?? "Who's in?").lineLimit(1).minimumScaleFactor(0.6)
                }
                .font(rounded(26, .heavy))
                Group {
                    if let side, let score = side.score {
                        Text(done ? score.formatted() : "played ✓")
                    } else {
                        Text(side == nil ? "tap to accept" : "up next…").foregroundStyle(Palette.softInk)
                    }
                }
                .font(rounded(done ? 34 : 22, .heavy))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(DoodleCard(fill: .white.opacity(crowned ? 0.95 : side == nil ? 0.4 : 0.75),
                                   stroke: Palette.ink.opacity(side == nil ? 0.3 : 0.55), seed: seed, corner: 22))
        }
    }
}

// MARK: - Home tile

/// The Versus card under the daily games.
struct VersusTile: View {
    var expanded: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if expanded {
                    HStack(spacing: 12) {
                        VersusMascots(size: 56)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("MapTap Versus").font(rounded(22, .heavy))
                            Text("1v1: challenge a friend, same places, best score wins")
                                .font(rounded(14, .medium)).foregroundStyle(Palette.softInk)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: "bolt.circle.fill").font(.system(size: 34)).foregroundStyle(Palette.ink.opacity(0.75))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                } else {
                    VStack(spacing: 2) {
                        VersusMascots(size: 40).frame(height: 64)
                        Text("Versus").font(rounded(16, .heavy)).lineLimit(1)
                        Text("1v1 MapTap").font(rounded(11, .medium)).foregroundStyle(Palette.softInk).lineLimit(1)
                    }
                    .padding(.vertical, 10).padding(.horizontal, 6)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(
                DoodleCard(fill: .white.opacity(0.0), seed: 9)
                    .background(LinearGradient(colors: VersusLook.wash, startPoint: .top, endPoint: .bottom),
                                in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            )
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("Play MapTap Versus")
        .accessibilityIdentifier("versusTile")
    }
}

// MARK: - A tapped Versus bubble

struct VersusScreen: View {
    @ObservedObject var model: AppModel
    @State private var askingName = false
    @State private var typedName = ""

    var body: some View {
        if let match = model.versus {
            let me = model.localID
            let turn = match.turn(for: me)
            let winner = match.winnerID
            ZStack {
                ScrollView {
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            VersusMascots(size: 54, leftMood: turn == .finished ? .happy : .focused)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("MapTap Versus").font(rounded(22, .heavy))
                                Text(match.headline).font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
                                    .lineLimit(2)
                            }
                            Spacer()
                        }
                        VStack(spacing: 6) {
                            ForEach(Array(match.sides.enumerated()), id: \.element.id) { i, side in
                                SideRow(side: side, isYou: side.id == me, done: turn == .finished,
                                        crowned: side.id == winner, index: i)
                            }
                            if match.sides.count < 2 {
                                SideRow(side: nil, isYou: false, done: false, crowned: false, index: 1)
                            }
                        }
                        Text(hint(match, turn)).font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
                            .multilineTextAlignment(.center)
                        actions(match, turn)
                        Button { model.goHome() } label: { Label("Daily games", systemImage: "sparkles") }
                            .buttonStyle(PillStyle(fill: Game.maptap.tint))
                    }
                    .padding(16)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
                if turn == .finished, winner == me { Confetti().allowsHitTesting(false) }
            }
            .alert("Your MapTap name", isPresented: $askingName) {
                TextField("MapTap nickname", text: $typedName).autocorrectionDisabled().textInputAutocapitalization(.never)
                Button("Send challenge") {
                    let n = typedName.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !n.isEmpty { model.maptapName = n; model.sendVersusInvite() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Friends challenge you by this name. It's shown on your MapTap profile.")
            }
        }
    }

    @ViewBuilder private func actions(_ match: VersusMatch, _ turn: VersusMatch.Turn) -> some View {
        switch turn {
        case .open:
            Button { model.playVersus() } label: { Label("Accept \(match.host.name)'s challenge", systemImage: "bolt.fill") }
                .buttonStyle(PillStyle(fill: VersusLook.tint))
                .accessibilityIdentifier("versusPlay")
        case .yourTurn:
            Button { model.playVersus() } label: { Label("Play your turn", systemImage: "play.fill") }
                .buttonStyle(PillStyle(fill: VersusLook.tint))
                .accessibilityIdentifier("versusPlay")
        case .waiting, .watching:
            Button { model.playVersus() } label: { Label("Open MapTap Versus", systemImage: "globe.americas.fill") }
                .buttonStyle(PillStyle(fill: .white.opacity(0.85)))
        case .finished:
            Button { rematch() } label: { Label("Rematch", systemImage: "arrow.triangle.2.circlepath") }
                .buttonStyle(PillStyle(fill: VersusLook.tint))
                .accessibilityIdentifier("versusRematch")
        }
    }

    private func rematch() {
        if model.myMapTapName != nil { model.sendVersusInvite() } else { typedName = ""; askingName = true }
    }

    private func hint(_ match: VersusMatch, _ turn: VersusMatch.Turn) -> String {
        switch turn {
        case .open: return "You'll play the same places as \(match.host.name). Needs a free MapTap account: sign in on MapTap's page."
        case .yourTurn:
            let them = match.sides.first { $0.score != nil }?.name ?? "Your friend"
            return "\(them) has played. Their score stays hidden until you finish."
        case .waiting:
            if match.challenge == nil { return "Waiting for someone to accept. Whoever does plays first." }
            return "Waiting for \(match.sides.first { $0.score == nil }?.name ?? "your friend") to play."
        case .watching: return "This one's between \(match.sides.map(\.name).joined(separator: " and ")). Start your own from the home screen."
        case .finished: return match.winnerID == VersusMatch.draw ? "Dead even. MapTap couldn't split you." : "Scored and ranked by MapTap. Elo moves on rated matches."
        }
    }

    private struct SideRow: View {
        let side: VersusMatch.Side?
        let isYou: Bool
        let done: Bool
        let crowned: Bool
        let index: Int

        var body: some View {
            HStack(spacing: 8) {
                Group {
                    if crowned {
                        Image(systemName: "crown.fill").foregroundStyle(Palette.butter)
                            .shadow(color: Palette.ink.opacity(0.3), radius: 0, x: 1, y: 1)
                    } else {
                        Image(systemName: side?.score != nil ? "checkmark.circle.fill" : "bubble.left.fill")
                            .foregroundStyle(side?.score != nil ? Palette.mint : .white)
                    }
                }
                .frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(side.map { isYou ? "\($0.name) (you)" : $0.name } ?? "Who's in?").font(rounded(17, .bold)).lineLimit(1)
                    if let mt = side?.mt { Text("on MapTap: \(mt)").font(rounded(11, .medium)).foregroundStyle(Palette.softInk) }
                    if done || isYou, let rounds = side?.rounds, !rounds.isEmpty {
                        Text(rounds.map(String.init).joined(separator: " · ")).font(rounded(11, .semibold)).foregroundStyle(Palette.softInk)
                    }
                }
                Spacer()
                Group {
                    if let score = side?.score { Text(done || isYou ? "\(score.formatted()) pts" : "played") }
                    else { Text(side == nil ? "—" : "up next").foregroundStyle(Palette.softInk) }
                }
                .font(rounded(17, .heavy))
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(DoodleCard(fill: .white.opacity(side == nil ? 0.4 : 0.75), seed: Double(index), corner: 18))
        }
    }
}

// MARK: - While playing Versus

/// The bar under the header while Versus is open: what to do, or the score MapTap just took.
struct VersusBanner: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            if let play = model.versusPlay {
                VersusMascots(size: 30, leftMood: .starry)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Got it! \(play.score.formatted()) points").font(rounded(16, .heavy))
                    Text(play.outcome == nil ? "Send it so your friend knows it's their turn" : "Send the result to the chat")
                        .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                }
                Spacer(minLength: 0)
                Button { model.sendVersusPlay() } label: { Label("Send", systemImage: "paperplane.fill") }
                    .buttonStyle(PillStyle(fill: Palette.blush))
                    .accessibilityIdentifier("versusSend")
            } else {
                Image(systemName: "lightbulb.fill").foregroundStyle(Palette.butter)
                    .shadow(color: Palette.ink.opacity(0.35), radius: 0, x: 1, y: 1)
                Text(tip).font(rounded(12, .medium)).lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(LinearGradient(colors: model.versusPlay == nil ? [VersusLook.wash[0], VersusLook.wash[0]] : [Palette.butter.opacity(0.5), VersusLook.wash[1]],
                                   startPoint: .leading, endPoint: .trailing))
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink.opacity(0.12)).frame(height: 1) }
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: model.versusPlay)
    }

    private var tip: String {
        let turn = model.versus?.turn(for: model.localID)
        switch turn {
        case .open?: return "Sign in to MapTap, then start the match against \(model.versus?.host.mt ?? "your friend"). Your score comes back here."
        case .yourTurn?: return "Sign in to MapTap if asked, then play. Your score comes back here when you finish."
        // No Challenge button while a match is under way, so don't point at one.
        case .waiting?: return "Waiting on the other side of this match. Scores show here once both have played."
        case .watching?: return "This match is between two friends. Start your own from the home screen."
        default:
            return model.myMapTapName == nil
                ? "Sign in to MapTap (free), then tap Challenge to send the chat a 1v1."
                : "Tap Challenge to send the chat a 1v1, or start a match on MapTap and send your score."
        }
    }
}

/// A sign-in window MapTap opened, over the game, with a way out.
struct PopupSheet: View {
    @ObservedObject var model: AppModel

    var body: some View {
        if let popup = model.popup {
            VStack(spacing: 0) {
                HStack {
                    Text("Sign in").font(rounded(16, .heavy))
                    Spacer()
                    Button { model.closePopup() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 24)) }
                        .accessibilityLabel("Close sign-in")
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(VersusLook.wash[0])
                WebViewContainer(webView: popup).id(ObjectIdentifier(popup))
            }
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.ink.opacity(0.4), lineWidth: 1.5))
            .padding(10)
            .transition(.move(edge: .bottom))
        }
    }
}
