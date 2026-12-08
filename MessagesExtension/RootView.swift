import Messages
import SwiftUI
import WebKit

private let abyss = Color(red: 0.03, green: 0.09, blue: 0.18)
private let glow = Color(red: 0.36, green: 0.89, blue: 0.95)
private let coral = Color(red: 1.0, green: 0.42, blue: 0.55)
private let gold = Color(red: 1.0, green: 0.80, blue: 0.28)

struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ZStack {
            LinearGradient(colors: [abyss, Color(red: 0.01, green: 0.03, blue: 0.08)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            switch model.screen {
            case .diving where model.presentationStyle == .expanded:
                DiveView(model: model)
            case .diving:
                CompactDivingView(model: model)
            case .scores:
                ScoresView(model: model)
            case .home:
                HomeView(model: model)
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Home (compact drawer)

private struct HomeView: View {
    @ObservedObject var model: AppModel
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(spacing: 12) {
            Text("KRILLION")
                .font(.system(size: 26, weight: .heavy, design: .monospaced))
                .foregroundStyle(glow)
                .shadow(color: glow.opacity(0.6), radius: 8)

            if let game = model.game, !game.players.isEmpty {
                Text("\(names(game)) dove into \(game.title). Your turn!")
                    .font(.system(.footnote, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.8))
            } else {
                Text("Play today's dive, then send your depth. Friends take their turn and the scores show once everyone's done.")
                    .font(.system(.footnote, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.7))
            }

            TextField("Your name", text: $model.name)
                .focused($nameFocused)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
                .padding(10)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

            Button { model.dive() } label: {
                Label("Play today's dive", systemImage: "water.waves").frame(maxWidth: .infinity)
            }
            .buttonStyle(DiveButtonStyle(fill: coral))
        }
        .padding(16)
        .frame(maxWidth: 460)
        // Typing in the compact drawer is cramped; expand when the name field is tapped.
        .onChange(of: nameFocused) { _, focused in
            if focused { model.requestStyle(.expanded) }
        }
    }

    private func names(_ game: GameState) -> String {
        let all = game.players.map(\.name)
        return all.count <= 2 ? all.joined(separator: " and ") : "\(all[0]) and \(all.count - 1) others"
    }
}

// MARK: - Diving

private struct DiveView: View {
    @ObservedObject var model: AppModel
    @State private var askingForScore = false
    @State private var typedScore = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button { model.close() } label: { Image(systemName: "xmark").font(.headline) }
                    .foregroundStyle(.white.opacity(0.8))
                    .accessibilityLabel("Close Krillion")
                if model.isLoading { ProgressView().tint(glow) }
                Spacer()
                if let result = model.captured {
                    Button { model.send(result) } label: {
                        Label("Send \((result.score * 10).formatted()) m to chat", systemImage: "paperplane.fill")
                    }
                    .buttonStyle(DiveButtonStyle(fill: coral))
                } else {
                    Button("Done? Send score") { askingForScore = true }
                        .buttonStyle(DiveButtonStyle(fill: glow.opacity(0.25)))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(abyss)

            WebViewContainer(webView: model.webView)
                .ignoresSafeArea(edges: .bottom)
        }
        .alert("Send your score", isPresented: $askingForScore) {
            TextField("Points (e.g. 375)", text: $typedScore).keyboardType(.numberPad)
            Button("Send") {
                if let points = Int(typedScore.filter(\.isNumber)), points > 0 {
                    model.send(.init(dive: nil, score: points))
                }
                typedScore = ""
            }
            Button("Cancel", role: .cancel) { typedScore = "" }
        } message: {
            Text("Tip: tap Krillion's Share button on your results and the score is picked up for you.")
        }
    }
}

private struct CompactDivingView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 12) {
            if let result = model.captured {
                Text("\((result.score * 10).formatted()) m")
                    .font(.system(size: 28, weight: .heavy, design: .monospaced))
                    .foregroundStyle(gold)
                Button { model.send(result) } label: { Label("Send to chat", systemImage: "paperplane.fill") }
                    .buttonStyle(DiveButtonStyle(fill: coral))
            } else {
                Text("Mid-dive")
                    .font(.system(.headline, design: .monospaced))
                    .foregroundStyle(glow)
            }
            HStack {
                Button("Back to dive") { model.requestStyle(.expanded) }
                    .buttonStyle(DiveButtonStyle(fill: glow.opacity(0.25)))
                Button("Close") { model.close() }
                    .buttonStyle(DiveButtonStyle(fill: Color.white.opacity(0.08)))
            }
        }
        .padding(16)
    }
}

// MARK: - Scoreboard (after you've played)

private struct ScoresView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        if let game = model.game {
            let expected = max(model.chatSize, game.players.count)
            let waiting = game.waitingCount(expected: expected)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(game.title.uppercased())
                        .font(.system(size: 22, weight: .heavy, design: .monospaced))
                        .foregroundStyle(glow)
                    ForEach(Array(game.ranked.enumerated()), id: \.element.id) { index, player in
                        HStack {
                            Text(index == 0 && waiting == 0 ? "🏆" : "\(index + 1).").frame(width: 32, alignment: .leading)
                            Text(player.id == model.localID ? "\(player.name) (you)" : player.name)
                            Spacer()
                            Text("\(player.meters.formatted()) m")
                                .foregroundStyle(index == 0 ? gold : .white)
                        }
                        .font(.system(.body, design: .monospaced).weight(.semibold))
                        .foregroundStyle(.white)
                    }
                    Text(waiting == 0 ? "Everyone has surfaced." : "Waiting for \(waiting) more…")
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.top, 4)
                }
                .padding(16)
                .frame(maxWidth: 460, alignment: .leading)
            }
        }
    }
}

// MARK: - Bits

private struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

private struct DiveButtonStyle: ButtonStyle {
    var fill: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .monospaced).weight(.bold))
            .foregroundStyle(.white)
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .background(fill, in: RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
