import Messages
import SwiftUI
import WebKit

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

struct RootView: View {
    @ObservedObject var model: AppModel
    @State private var typedName = ""

    var body: some View {
        ZStack {
            Backdrop(colors: backdropColors)
            switch model.screen {
            case .playing where model.presentationStyle == .expanded:
                if model.current.isNative, let quiz = model.quiz {
                    PopQuizView(model: model, session: quiz)
                } else {
                    PlayView(model: model)
                }
            case .playing:
                CompactPlayingView(model: model)
            case .scores:
                ScoresView(model: model)
            case .home:
                if model.presentationStyle == .expanded {
                    ScrollView { HomeView(model: model).frame(maxWidth: .infinity) }.scrollBounceBehavior(.basedOnSize)
                } else {
                    HomeView(model: model)
                }
            case .club:
                ClubView(model: model)
            case .stamps:
                StampBookView(model: model)
            case .stickers:
                StickersView(model: model)
            case .versus:
                VersusScreen(model: model)
            case .card:
                CardScreen(model: model)
            }
            if model.askTesterName {
                #if TESTER_LOG
                TesterNameCard(model: model)
                #endif
            } else if let stamp = model.newStamps.first {
                Moment { model.newStamps.removeFirst() } content: { landed in
                    StampUnlock(stamp: stamp, landed: landed, size: model.presentationStyle == .expanded ? 140 : 90)
                }
                .id(stamp)
            } else if let game = model.newGames.first {
                Moment { model.newGames.removeFirst() } content: { landed in
                    GameUnlock(game: game, landed: landed, size: model.presentationStyle == .expanded ? 140 : 90)
                }
                .id(game)
            }
        }
        .foregroundStyle(Palette.ink)
        .preferredColorScheme(.light)
        .alert("What should friends call you?", isPresented: $model.askingName) {
            TextField("Your name", text: $typedName).autocorrectionDisabled()
            Button("Send") { model.finishNaming(typedName); typedName = "" }
            Button("Skip", role: .cancel) { model.finishNaming(""); typedName = "" }
        } message: {
            Text("It shows next to your score in the chat. Change it any time in the Your name box on the home screen.")
        }
    }

    private var backdropColors: [Color] {
        model.screen == .home ? [Palette.cream, Palette.lilac]
            : model.screen == .card ? CardBubble.wash
            : model.screen == .versus || (model.screen == .playing && model.versusMode) ? VersusLook.wash : model.current.wash
    }
}

// MARK: - Background

/// Pastel wash with bubbles and sparkles drifting up.
private struct Backdrop: View {
    var colors: [Color]

    var body: some View {
        ZStack {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                FloatingBits(phase: context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000), count: 12)
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.4), value: colors)
    }
}

// MARK: - Home: pick today's game

private struct HomeView: View {
    @ObservedObject var model: AppModel
    @FocusState private var nameFocused: Bool

    private var expanded: Bool { model.presentationStyle == .expanded }
    /// The tapped bubble's game, when it's your turn on it.
    private var invite: GameState? {
        guard let game = model.game, !game.players.isEmpty, !model.hasPlayedThisGame else { return nil }
        return game
    }

    var body: some View {
        VStack(spacing: expanded ? 16 : 8) {
            HStack(alignment: .center, spacing: 8) {
                Text("Daily Doodle Club")
                    .font(rounded(expanded ? 28 : 19, .heavy))
                    .lineLimit(expanded ? 1 : 2).minimumScaleFactor(0.7)
                if expanded { Sparkle().fill(Palette.butter).frame(width: 14, height: 14) }
                Spacer(minLength: 4)
                if !expanded {
                    RoundButton(icon: "🏆", label: "Club leaderboard", fill: Palette.butter) { model.showClub() }
                    RoundButton(icon: "📖", label: "Stamp book", fill: Palette.lavender) { model.showStamps() }
                    RoundButton(icon: "😜", label: "Stickers", fill: Palette.blush) { model.showStickers() }
                }
                // Easy to spot: a butter-yellow pencil tag while it's empty, so nobody stays "Player".
                let unnamed = model.name.trimmingCharacters(in: .whitespaces).isEmpty
                HStack(spacing: 4) {
                    Image(systemName: "pencil").font(.system(size: 12, weight: .heavy))
                    TextField("", text: $model.name, prompt: Text("Your name").foregroundStyle(Palette.ink.opacity(0.75)))
                        .focused($nameFocused)
                        .autocorrectionDisabled()
                        .font(rounded(14, .bold))
                        .accessibilityLabel("Your name")
                }
                .foregroundStyle(Palette.ink)
                .padding(.vertical, 6).padding(.horizontal, 9)
                .frame(width: 112)
                .background(DoodleCard(fill: unnamed ? Palette.butter : .white, stroke: Palette.ink.opacity(0.85), seed: 4, corner: 14))
                .onTapGesture { nameFocused = true }
            }
            if expanded {
                HStack(spacing: 8) {
                    Button { model.showClub() } label: { Text("🏆 Wins") }.buttonStyle(PillStyle(fill: Palette.butter))
                    Button { model.showStamps() } label: { Text("📖 Stamps") }.buttonStyle(PillStyle(fill: Palette.lavender))
                    Button { model.showStickers() } label: { Text("😜 Stickers") }.buttonStyle(PillStyle(fill: Palette.blush))
                }
                .lineLimit(1)
            }

            if expanded {
                if let chat = model.clubStore?.chatKey, model.earnsStamps {
                    WinnerShelf(chat: chat, friends: model.friendNames, send: model.playCard).id(chat)
                }
            }
            if let invite {
                Text("\(names(invite)) \(invite.game.playedVerb) \(invite.title). Your turn!")
                    .font(rounded(14, .bold))
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 6).padding(.horizontal, 12)
                    .background(DoodleCard(fill: invite.game.tint.opacity(0.45), seed: 7, corner: 16))
            } else if let soon = model.comingSoon {
                Text("\(soon.name) is coming soon to Daily Doodle Club. Pick another game for now!")
                    .font(rounded(14, .bold))
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 6).padding(.horizontal, 12)
                    .background(DoodleCard(fill: Palette.butter.opacity(0.45), seed: 7, corner: 16))
            } else {
                HowToSteps(expanded: expanded)
            }

            let days = model.stampBook.unlockDays
            let isLocked = { (game: Game) in days < game.unlockDays && invite?.game != game && model.playedToday(game) == nil }
            let locked = Game.playable.filter(isLocked)
            // Dles goes last, after Versus.
            let open = Game.playable.filter { !isLocked($0) }
            let cards = ForEach(open.filter { $0 != .dles }) { game in card(game) }
            let dlesCard = ForEach(open.filter { $0 == .dles }) { game in card(game) }
            if expanded {
                VStack(spacing: 12) { cards }
                VersusTile(expanded: true) { model.playVersus() }
                dlesCard
                LockedTiles(games: locked, daysPlayed: days)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        cards.frame(width: 112)
                        VersusTile(expanded: false) { model.playVersus() }.frame(width: 112)
                        dlesCard.frame(width: 112)
                        ForEach(locked) { LockedTile(game: $0, days: $0.unlockDays - days) }.frame(width: 112)
                    }
                    .padding(.vertical, 6).padding(.trailing, 6)   // room for "your turn!"
                }
                .scrollIndicators(.hidden)
            }

            #if DEBUG
            Picker("Debug: play as", selection: $model.debugSeat) {
                Text("Debug: me").tag(0); Text("Sam").tag(1); Text("Kim").tag(2)
            }
            .pickerStyle(.segmented).controlSize(.mini).font(rounded(11))
            .frame(maxWidth: 240)
            .accessibilityIdentifier("debugSeat")
            Button(model.debugThreeInChat ? "Debug: 3 in chat ✓" : "Debug: 3 in chat") { model.debugThreeInChat.toggle() }
                .font(rounded(11, .bold)).buttonStyle(.bordered).controlSize(.mini)
                .accessibilityIdentifier("debugThreeInChat")
            #endif
            if expanded { Spacer(minLength: 0) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, expanded ? 20 : 10)
        .frame(maxWidth: 520)
        // Typing in the compact drawer is cramped; expand when the name field is tapped.
        .onChange(of: nameFocused) { _, focused in
            if focused { model.requestStyle(.expanded) }
        }
    }

    private func names(_ game: GameState) -> String { GameState.nameList(game.players.map(\.name)) }

    private func card(_ game: Game) -> some View {
        // The Dles card always opens the list (or a friend's dle), never one game you've played.
        let played = invite?.game == game || game == .dles ? nil : model.playedToday(game)
        return GameCard(game: game, expanded: expanded, highlighted: invite?.game == game, played: played, score: played.flatMap { $0.players.first { $0.id == model.localID } }.map { game.format($0.score, outOf: $0.outOf) },
                        others: others(game, invite: invite)) {
            if let played { model.openToday(played) } else { model.play(game) }
        }
    }

    /// Friends who have played today's game when you haven't yet, as far as this phone knows.
    private func others(_ game: Game, invite: GameState?) -> [String] {
        if game == .dles, invite?.game != .dles { return [] }
        guard model.playedToday(game) == nil else { return [] }
        let known = invite?.game == game ? invite : model.soFar(game)
        return (known?.players ?? []).filter { $0.id != model.localID }.map(\.name)
    }
}

// MARK: - Playing

private struct PlayView: View {
    @ObservedObject var model: AppModel
    @State private var askingForScore = false
    @State private var typedScore = ""
    @State private var showTips = true
    @State private var askingMapTapName = false
    #if TESTER_LOG
    @State private var hintsOpen = false
    #endif
    @State private var typedMapTapName = ""

    var body: some View {
        let game = model.current
        let versus = model.versusMode
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { model.goHome() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold, design: .rounded))
                        .padding(8)
                }
                .accessibilityLabel("Back to games")
                if versus {
                    VersusMascots(size: 26)
                    Text("Versus").font(rounded(18, .heavy))
                } else {
                    #if TESTER_LOG
                    if game == .krillion && model.canHint {
                        Button { hintsOpen.toggle() } label: {
                            Mascot(game: game, size: 34)
                                .background(Circle().fill(hintsOpen ? Color.white : Color.clear))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(hintsOpen ? "Hide mixed picks" : "Show mixed picks")
                    } else {
                        Mascot(game: game, size: 34)
                    }
                    #else
                    Mascot(game: game, size: 34)
                    #endif
                    Text(model.playingName).font(rounded(18, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    if game == .dles, model.dle != nil {
                        Button { model.pickAnotherDle() } label: { Image(systemName: "square.grid.2x2").font(.system(size: 15, weight: .bold)) }
                            .accessibilityLabel("Pick another dle")
                            .accessibilityIdentifier("pickAnotherDle")
                    }
                }
                if model.isLoading { ProgressView().controlSize(.small).tint(Palette.ink) }
                Spacer(minLength: 4)
                #if DEBUG
                Button(versus ? "Fake versus" : "Fake share") { versus ? model.debugFakeVersus() : model.debugFakeShare() }
                    .font(rounded(11, .bold))
                    .buttonStyle(.bordered).controlSize(.mini)
                    .accessibilityIdentifier("fakeShare")
                #endif
                if versus {
                    if let play = model.versusPlay {
                        Button { model.sendVersusPlay() } label: {
                            Label("Send \(play.score.formatted())", systemImage: "paperplane.fill").lineLimit(1)
                        }
                        .buttonStyle(PillStyle(fill: Palette.blush))
                    } else if model.versus == nil || model.versus?.isFinished == true {
                        Button { challenge() } label: { Label("Challenge", systemImage: "bolt.fill").lineLimit(1) }
                            .buttonStyle(PillStyle(fill: VersusLook.tint))
                            .accessibilityIdentifier("versusChallenge")
                    }
                } else if let capture = model.captured, capture.game == game {
                    Button { model.send(capture) } label: {
                        Label("Send \(capture.format())", systemImage: "paperplane.fill").lineLimit(1)
                    }
                    .buttonStyle(PillStyle(fill: Palette.blush))
                    .transition(.scale.combined(with: .opacity))
                } else if game == .dles && model.dle == nil {
                    // Nothing to score until a game is picked from the list.
                    EmptyView()
                } else {
                    Button("Enter score") { askingForScore = true }
                        .buttonStyle(PillStyle(fill: .white.opacity(0.85)))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LinearGradient(colors: game.wash, startPoint: .leading, endPoint: .trailing))
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink.opacity(0.15)).frame(height: 1) }
            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: model.captured)

            if versus {
                VersusBanner(model: model)
            } else if let capture = model.captured, capture.game == game {
                GotItBanner(game: game, capture: capture) { model.send(capture) }
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if game == .dles && model.dle == nil {
                DlesPickBanner()
            } else if showTips {
                TipBanner(game: game, name: model.playingName) { withAnimation(.spring) { showTips = false } }
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            if !versus && !(game == .dles && model.dle == nil) {
                PlayedSoFar(game: game, state: model.soFar(game), chatSize: model.chatSize, me: model.localID)
            }

            #if TESTER_LOG
            if hintsOpen && game == .krillion && !versus && model.canHint && model.captured == nil {
                DivePanel(model: model)
            }
            #endif
            WebViewContainer(webView: model.webView)
                .padding(.bottom, model.keyboardOverlap)
                .ignoresSafeArea(edges: .bottom)
                .overlay {
                    if model.loadFailed || model.loadStalled { LoadFailedView(model: model) }
                }
                .overlay { PopupSheet(model: model).animation(.spring, value: model.popup) }
        }
        .alert("Your MapTap name", isPresented: $askingMapTapName) {
            TextField("MapTap nickname", text: $typedMapTapName).autocorrectionDisabled().textInputAutocapitalization(.never)
            Button("Send challenge") {
                let n = typedMapTapName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !n.isEmpty { model.maptapName = n; model.sendVersusInvite() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Friends challenge you by this name. Signed in to MapTap? It's filled in for you.")
        }
        .alert("Send your \(model.playingName) score", isPresented: $askingForScore) {
            TextField(game.manualPrompt, text: $typedScore).keyboardType(.numberPad)
            if game == .dles, let picked = model.dle {
                // Any dle: say which way it scores.
                Button("Guesses (fewer wins)") { sendDle(picked, lowerIsBetter: true) }
                Button("Points (more wins)") { sendDle(picked, lowerIsBetter: false) }
            } else {
                Button("Send") {
                    if let score = Int(typedScore.filter(\.isNumber)), score >= 0, score <= (game.maxScore ?? .max),
                       score > 0 || game == .kabloom {
                        model.send(Capture(game: game, day: nil, score: score))
                    }
                    typedScore = ""
                }
            }
            Button("Cancel", role: .cancel) { typedScore = "" }
        } message: {
            Text("Tip: tap \(model.playingName)'s own Share button on your results and the score is picked up for you.")
        }
    }

    private func sendDle(_ picked: Dle, lowerIsBetter: Bool) {
        defer { typedScore = "" }
        guard let score = Int(typedScore.filter(\.isNumber)), score > 0 else { return }
        var dle = picked
        // Keep what a share already told us; a typed score only says which way it goes.
        if dle.lo != lowerIsBetter { dle.lo = lowerIsBetter; dle.m = nil; dle.t = nil }
        model.send(Capture(game: .dles, day: nil, score: score, dle: dle))
    }

    /// Sends the chat a Versus challenge, asking for your MapTap name first if MapTap hasn't told us.
    private func challenge() {
        if model.myMapTapName != nil { model.sendVersusInvite() } else { typedMapTapName = ""; askingMapTapName = true }
    }
}

/// The three steps, as doodled numbered chips.
private struct HowToSteps: View {
    var expanded: Bool

    private let steps: [(String, String)] = [
        ("gamecontroller.fill", "Play today's game"),
        ("square.and.arrow.up", "Tap its Share / Copy"),
        ("paperplane.fill", "Send it here"),
    ]

    var body: some View {
        HStack(spacing: expanded ? 8 : 5) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                HStack(spacing: 4) {
                    Text("\(i + 1)")
                        .font(rounded(expanded ? 12 : 10, .heavy))
                        .frame(width: expanded ? 18 : 15, height: expanded ? 18 : 15)
                        .background(Palette.confetti[i * 2 % Palette.confetti.count], in: Circle())
                        .overlay(Circle().stroke(Palette.ink.opacity(0.5), lineWidth: 1))
                    Text(expanded ? step.1 : ["Play", "Share", "Send"][i])
                        .font(rounded(expanded ? 12 : 12, .bold))
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                if i < steps.count - 1 {
                    Image(systemName: "arrow.right").font(.system(size: 9, weight: .heavy)).foregroundStyle(Palette.softInk)
                }
            }
        }
        .padding(.vertical, 5).padding(.horizontal, 10)
        .background(DoodleCard(fill: .white.opacity(0.6), stroke: Palette.ink.opacity(0.35), seed: 11, corner: 14))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("How to play: play today's game, tap its Share or Copy button, then send it here.")
    }
}

/// While playing: what to tap at the end of this game.
private struct TipBanner: View {
    var game: Game
    var name: String
    var dismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "lightbulb.fill").foregroundStyle(Palette.butter)
                .shadow(color: Palette.ink.opacity(0.35), radius: 0, x: 1, y: 1)
            VStack(alignment: .leading, spacing: 1) {
                Text("When you finish, tap \(name)'s").font(rounded(12, .medium))
                HStack(spacing: 4) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .font(rounded(11, .heavy))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(.white, in: Capsule())
                        .overlay(Capsule().stroke(Palette.ink.opacity(0.5), lineWidth: 1))
                    Text("(\(game.shareButtonHint)), then Send.").font(rounded(12, .medium))
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
            }
            Spacer(minLength: 0)
            Button(action: dismiss) { Image(systemName: "xmark").font(.system(size: 11, weight: .heavy)).padding(6) }
                .accessibilityLabel("Hide tip")
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(game.wash[0].opacity(0.9))
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink.opacity(0.12)).frame(height: 1) }
    }
}

/// Dles, before a game is picked: what to do on the list.
private struct DlesPickBanner: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("🧩").font(.system(size: 20))
            VStack(alignment: .leading, spacing: 1) {
                Text("Pick any game below").font(rounded(13, .heavy))
                Text("Play it, tap its Share or Copy button, then Send. Friends get the same game.")
                    .font(rounded(11, .medium)).foregroundStyle(Palette.softInk).lineLimit(2).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(Game.dles.wash[0].opacity(0.9))
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink.opacity(0.12)).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}

/// A happy confirmation once the game's share has been picked up.
private struct GotItBanner: View {
    var game: Game
    var capture: Capture
    var send: () -> Void
    @State private var pop = false

    var body: some View {
        HStack(spacing: 10) {
            Mascot(game: game, size: 40)
                .rotationEffect(.degrees(pop ? -6 : 6))
                .scaleEffect(pop ? 1.08 : 0.92)
            VStack(alignment: .leading, spacing: 0) {
                Text(capture.gotIt).font(rounded(17, .heavy))
                Text("Tap Send to drop it in the chat").font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
            }
            Spacer(minLength: 0)
            Button(action: send) { Label("Send", systemImage: "paperplane.fill") }
                .buttonStyle(PillStyle(fill: Palette.blush))
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(
            ZStack {
                LinearGradient(colors: [Palette.butter.opacity(0.5), game.wash[0]], startPoint: .leading, endPoint: .trailing)
                FloatingBits(phase: 1, count: 6)
            }
        )
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink.opacity(0.12)).frame(height: 1) }
        .onAppear {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.4).repeatCount(3, autoreverses: true)) { pop = true }
        }
    }
}

/// Shown over the page when the game's site can't be reached.
private struct LoadFailedView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let game = model.current
        ZStack {
            LinearGradient(colors: game.wash, startPoint: .top, endPoint: .bottom)
            FloatingBits(phase: 3, count: 10)
            VStack(spacing: 14) {
                BouncyMascot(game: game, size: 120)
                Text(model.loadFailed ? "Couldn't reach \(model.playingHost)" : "Taking a while…").font(rounded(20, .heavy))
                Text("Check your connection and try again. Already played? Tap Enter score.")
                    .font(rounded(14, .medium)).foregroundStyle(Palette.softInk)
                    .multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    Button { model.reload() } label: { Label("Try again", systemImage: "arrow.clockwise") }
                        .buttonStyle(PillStyle(fill: game.tint))
                    Button { model.openInSafari() } label: { Label("Open in Safari", systemImage: "safari") }
                        .buttonStyle(PillStyle(fill: .white))
                }
            }
            .padding(30)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

private struct CompactPlayingView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let game = model.current
        HStack(spacing: 16) {
            BouncyMascot(game: game, size: 90)
            VStack(alignment: .leading, spacing: 10) {
                if model.versusMode, let play = model.versusPlay {
                    Text("\(play.score.formatted()) pts").font(rounded(30, .heavy))
                    Button { model.sendVersusPlay() } label: { Label("Send to chat", systemImage: "paperplane.fill") }
                        .buttonStyle(PillStyle(fill: Palette.blush))
                } else if model.versusMode {
                    Text("Mid-Versus…").font(rounded(20, .heavy))
                } else if let capture = model.captured, capture.game == game {
                    Text(capture.format()).font(rounded(30, .heavy))
                    Button { model.send(capture) } label: { Label("Send to chat", systemImage: "paperplane.fill") }
                        .buttonStyle(PillStyle(fill: Palette.blush))
                } else {
                    Text("Mid-\(model.playingName)…").font(rounded(20, .heavy))
                }
                HStack {
                    Button("Back to game") { model.requestStyle(.expanded) }
                        .buttonStyle(PillStyle(fill: game.tint))
                    Button("Close") { model.close() }
                        .buttonStyle(PillStyle(fill: .white.opacity(0.8)))
                }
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
            let done = game.isFinished(expected: expected)
            let missed = game.missedNames(expected: expected, club: model.club?.club)
            let winners = Set(game.winners.map(\.id))
            ZStack {
                ScrollView {
                    VStack(spacing: 10) {
                        HStack(spacing: 12) {
                            BouncyMascot(game: game.game, size: 70)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(game.title).font(rounded(22, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                                Text(done ? game.winnerLine : "Waiting for \(waiting) more…")
                                    .font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
                            }
                            Spacer()
                        }
                        VStack(spacing: 6) {
                            ForEach(Array(game.ranked.enumerated()), id: \.element.id) { index, player in
                                PlayerScoreRow(game: game, player: player, index: index, done: done,
                                               isWinner: winners.contains(player.id), isYou: player.id == model.localID,
                                               viewer: model.localID)
                            }
                            // Missed the day: last place, as a 0.
                            ForEach(Array(missed.enumerated()), id: \.offset) { i, name in
                                MissedRow(game: game, name: name, index: game.players.count + i)
                            }
                            if !done {
                                ForEach(0..<min(waiting, 6), id: \.self) { i in
                                    WaitingRow(seed: Double(i))
                                }
                            }
                        }
                        if done, game.game == .popquiz {
                            ForEach(Array(QuizScore.greatMinds(game.players).prefix(3).enumerated()), id: \.offset) { _, m in
                                Text("🧵 \(m.2.joined(separator: " + ")) \(m.2.count > 2 ? "all" : "both") said “\(m.1)” on #\(m.0). Great minds, wrong answer.")
                                    .font(rounded(13, .semibold)).multilineTextAlignment(.center)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(DoodleCard(fill: Palette.butter.opacity(0.4), seed: 4, corner: 14))
                            }
                        }
                        if !done, game.players.contains(where: { $0.guesses != nil }) {
                            Text("🤫 Only friends who've played can see these guesses")
                                .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                        }
                        if model.bubbleMissing > 0 {
                            Text("This bubble was missing \(model.bubbleMissing == 1 ? "a player" : "\(model.bubbleMissing) players") who played in another bubble. Send one with everyone.")
                                .font(rounded(12, .medium)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                        }
                        if model.canResend {
                            Button { model.resend(game) } label: {
                                Label(model.bubbleMissing > 0 ? "Send everyone's scores" : "Send to chat again", systemImage: "paperplane.fill")
                            }
                                .buttonStyle(PillStyle(fill: Palette.blush))
                        }
                        HStack(spacing: 10) {
                            Button { model.goHome() } label: { Label("Play another", systemImage: "sparkles") }
                                .buttonStyle(PillStyle(fill: game.game.tint))
                            Button { model.showClub() } label: { Label("Leaderboard", systemImage: "trophy.fill") }
                                .buttonStyle(PillStyle(fill: Palette.butter))
                        }
                        .padding(.top, 4)
                    }
                    .padding(16)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
                if done { Confetti().allowsHitTesting(false) }
            }
        }
    }
}

/// A small round button on the compact home screen.
private struct RoundButton: View {
    let icon: String
    let label: String
    let fill: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(icon).font(.system(size: 16))
                .frame(width: 32, height: 32)
                .background(Circle().fill(fill.opacity(0.6)))
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel(label)
    }
}

// MARK: - Stickers

private struct StickersView: View {
    @ObservedObject var model: AppModel
    @State private var edition = Stamp.Edition.starter

    var body: some View {
        StickersPanel(edition: $edition, earned: Set(model.stampBook.earned.keys),
                      back: { model.goHome() }, openBook: { model.showStamps() }) { stamps in
            StickerDrawer(stamps: stamps).id(stamps)   // a new browser when the set changes
        }
    }
}

// MARK: - Stamp book

private struct StampBookView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let earned = model.stampBook.earned
        VStack(spacing: 8) {
            StampBookTitle(count: earned.keys.filter(Stamp.shown.contains).count).padding(.horizontal, 20).padding(.top, 14)
            GeometryReader { geo in
                TabView {
                    ForEach(Stamp.Edition.shown) { edition in
                        ScrollView {
                            StampPage(edition: edition, earned: earned, width: min(380, geo.size.width - 28))
                                .frame(maxWidth: .infinity).padding(.bottom, 44)
                        }
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
            }
            Button { model.goHome() } label: { Label("Pick a game", systemImage: "sparkles") }
                .buttonStyle(PillStyle(fill: Palette.lavender))
                .padding(.bottom, 10)
        }
    }
}

/// Covers the screen for a moment while a new stamp or game thunks down. Tap to skip.
private struct Moment<Content: View>: View {
    let done: () -> Void
    @ViewBuilder let content: (Bool) -> Content
    @State private var landed = false
    @State private var finished = false

    var body: some View {
        ZStack {
            Color.white.opacity(0.65).ignoresSafeArea()
            content(landed)
            if landed { Confetti().allowsHitTesting(false) }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: finish)
        .task {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { landed = true }
            try? await Task.sleep(for: .seconds(0.2))
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { finish() }
        }
    }

    private func finish() {
        if finished { return }
        finished = true
        done()
    }
}

// MARK: - Club: this week's leaderboard for this chat

private struct ClubView: View {
    @ObservedObject var model: AppModel
    @State private var allTime = false

    var body: some View {
        let saved = model.club
        let table = saved?.club.standings ?? []
        let leaders = Set((saved?.club.leaders ?? []).map(\.name))
        let days = Club.daysUntilReset()
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Text("🏆").font(.system(size: 44))
                        .rotationEffect(.degrees(-8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Club Leaderboard").font(rounded(24, .heavy))
                        Text(allTime ? "All time · never resets" : "This week · resets in \(days) day\(days == 1 ? "" : "s")")
                            .font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
                    }
                    Spacer()
                }
                Picker("Leaderboard", selection: $allTime) {
                    Text("This week").tag(false)
                    Text("All time").tag(true)
                }
                .pickerStyle(.segmented)
                if !allTime, let last = saved?.lastChampion {
                    Text("Last week: \(last) 👑")
                        .font(rounded(14, .bold))
                        .padding(.vertical, 6).padding(.horizontal, 12)
                        .background(DoodleCard(fill: Palette.butter.opacity(0.5), seed: 3, corner: 14))
                }
                if !allTime, let gpas = saved?.club.gpaStandings(today: Game.popquiz.todayKey()), !gpas.isEmpty {
                    GPABoard(rows: gpas)
                }
                if allTime, let rows = saved?.club.allTime, !rows.isEmpty {
                    AllTimeBoard(rows: rows)
                } else if table.isEmpty {
                    VStack(spacing: 6) {
                        Text(allTime ? "No winners yet" : "No winners yet this week").font(rounded(17, .bold))
                        Text("Finish a game with everyone in this chat and the wins land here.")
                            .font(rounded(13)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(DoodleCard(fill: .white.opacity(0.7), seed: 5, corner: 18))
                } else {
                    VStack(spacing: 6) {
                        ForEach(Array(table.enumerated()), id: \.element.name) { index, row in
                            HStack(spacing: 10) {
                                Text(leaders.contains(row.name) ? "🏆" : "\(index + 1)")
                                    .font(rounded(17, .heavy)).foregroundStyle(Palette.softInk)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.name).font(rounded(17, .bold)).lineLimit(1)
                                    Text(Game.playable.filter { $0.unlockDays == 0 || row.winsByGame[$0] != nil }.map { "\($0.emoji) \(row.winsByGame[$0] ?? 0)" }.joined(separator: "   "))
                                        .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text("\(row.wins)").font(rounded(22, .heavy))
                                    Text("win\(row.wins == 1 ? "" : "s") · \(row.played) played")
                                        .font(rounded(11, .medium)).foregroundStyle(Palette.softInk)
                                }
                            }
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(DoodleCard(fill: (leaders.contains(row.name) ? Palette.butter.opacity(0.45) : .white.opacity(0.75)),
                                                   seed: Double(index), corner: 18))
                        }
                    }
                }
                Button { model.goHome() } label: { Label("Pick a game", systemImage: "sparkles") }
                    .buttonStyle(PillStyle(fill: Palette.lavender))
                    .padding(.top, 4)
            }
            .padding(16)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }
}

private struct WaitingRow: View {
    var seed: Double
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "bubble.left.fill").foregroundStyle(.white).frame(width: 26)
                .shadow(color: Palette.ink.opacity(0.25), radius: 0, x: 1, y: 1)
            Text("waiting…").font(rounded(16, .semibold)).foregroundStyle(Palette.softInk)
            Spacer()
            HStack(spacing: 4) {
                ForEach(0..<3) { i in
                    Circle().fill(Palette.softInk).frame(width: 6, height: 6)
                        .opacity(pulse ? 1 : 0.3)
                        .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(i) * 0.2), value: pulse)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(DoodleCard(fill: .white.opacity(0.4), stroke: Palette.ink.opacity(0.3), seed: seed + 5, corner: 18))
        .onAppear { pulse = true }
    }
}

/// A short burst of pastel confetti and sparkles.
struct Confetti: View {
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSince(start)
            Canvas { ctx, size in
                guard t < 6 else { return }
                for i in 0..<60 {
                    let d = Double(i)
                    let x0 = (sin(d * 12.99) * 0.5 + 0.5) * size.width
                    let speed = 120 + (sin(d * 4.1) * 0.5 + 0.5) * 160
                    let delay = (sin(d * 7.7) * 0.5 + 0.5) * 1.2
                    let tt = max(0, t - delay)
                    let y = -20 + tt * speed
                    let x = x0 + sin(tt * 3 + d) * 18
                    let color = Palette.confetti[i % Palette.confetti.count]
                    let rect = CGRect(x: x, y: y, width: 9, height: 6)
                    var piece = ctx
                    piece.translateBy(x: rect.midX, y: rect.midY)
                    piece.rotate(by: .radians(tt * 4 + d))
                    piece.opacity = t > 4.5 ? max(0, (6 - t) / 1.5) : 1
                    let shape = i % 4 == 0
                        ? Sparkle().path(in: CGRect(x: -6, y: -6, width: 12, height: 12))
                        : Path(roundedRect: CGRect(x: -4.5, y: -3, width: 9, height: 6), cornerRadius: 2)
                    piece.fill(shape, with: .color(i % 4 == 0 ? Palette.butter : color))
                }
            }
        }
        .onAppear { start = Date() }
    }
}

// MARK: - Bits

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

/// Chunky rounded pill with a doodled outline.
struct PillStyle: ButtonStyle {
    var fill: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(rounded(14, .heavy))
            .foregroundStyle(Palette.ink)
            .padding(.vertical, 9)
            .padding(.horizontal, 14)
            .background(fill, in: Capsule())
            .overlay(Capsule().stroke(Palette.ink.opacity(0.55), lineWidth: 1.8))
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

/// Cards squish a little when pressed.

#if TESTER_LOG
// MARK: - Who's testing? (asked once, TestFlight builds only)

/// Asks for a first name once, so Abs can tell which friend is on which TestFlight build and phone.
struct TesterNameCard: View {
    @ObservedObject var model: AppModel
    @State private var typed = ""
    @FocusState private var focused: Bool

    private var expanded: Bool { model.presentationStyle == .expanded }

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: expanded ? 12 : 7) {
                Text("Who's testing? 👋")
                    .font(rounded(expanded ? 22 : 17, .heavy))
                Text("Abs is testing Daily Doodle Club with friends. Save your first name so Abs knows who's on which version and phone. Friends see it on your scores too.")
                    .font(rounded(expanded ? 15 : 13))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                TextField("First name", text: $typed)
                    .focused($focused)
                    .textContentType(.givenName)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .onSubmit { model.answerTester(typed) }
                    .font(rounded(16))
                    .multilineTextAlignment(.center)
                    .padding(.vertical, expanded ? 8 : 5).padding(.horizontal, 12)
                    .background(DoodleCard(fill: .white, seed: 5, corner: 14))
                    .accessibilityIdentifier("testerName")
                Text("If you save, the app sends Abs your name, the app version, your phone model, iOS version and a random ID for this install, plus a log of what happens in the app: games opened, scores read and sent, errors, and the share text of any score it couldn't read. No contacts, location or messages. Skip sends nothing.")
                        .font(rounded(expanded ? 12 : 11, .regular))
                        .foregroundStyle(Palette.ink.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button("Skip") { model.answerTester(nil) }
                        .buttonStyle(PillStyle(fill: Palette.lilac))
                        .accessibilityIdentifier("testerSkip")
                    Button("Save") { model.answerTester(typed) }
                        .buttonStyle(PillStyle(fill: Palette.butter))
                        .disabled(TesterLog.clean(typed) == nil)
                        .accessibilityIdentifier("testerSave")
                }
            }
            .padding(expanded ? 20 : 12)
            .background(DoodleCard(fill: Palette.cream, seed: 9, corner: 22))
            .padding(.horizontal, 16)
        }
        .onAppear {
            let current = model.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if typed.isEmpty, !current.isEmpty { typed = String(current.prefix(40)) }
        }
    }
}
#endif

/// This week's Pop Quiz GPA ranking for the chat.
private struct GPABoard: View {
    let rows: [Club.GPAStanding]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("📝 Pop Quiz GPA").font(rounded(17, .heavy))
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 10) {
                    Text(index == 0 ? "🍎" : "\(index + 1)").font(rounded(16, .heavy)).foregroundStyle(Palette.softInk).frame(width: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.name).font(rounded(16, .bold)).lineLimit(1)
                        Text("\(row.present) day\(row.present == 1 ? "" : "s")" + (row.absent > 0 ? " · \(row.absent) absent" : ""))
                            .font(rounded(11, .medium)).foregroundStyle(Palette.softInk)
                    }
                    Spacer()
                    Text(QuizGrade.format(row.gpa)).font(rounded(14, .semibold)).foregroundStyle(Palette.softInk)
                    Text(QuizGrade.letter(gpa: row.gpa)).font(rounded(20, .black)).frame(width: 36)
                }
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(DoodleCard(fill: index == 0 ? Palette.mint.opacity(0.45) : .white.opacity(0.75), seed: Double(index) + 2, corner: 16))
            }
        }
    }
}

#if TESTER_LOG
private struct DivePanel: View {
    @ObservedObject var model: AppModel
    @State private var rounds = [DiveHints.Round]()
    @State private var index = 0
    @State private var failed = false
    @State private var retry = 0

    var body: some View {
        HStack(spacing: 5) {
            if rounds.indices.contains(index) {
                Button { index -= 1 } label: {
                    Image(systemName: "chevron.left").frame(width: 32, height: 44)
                }.disabled(index == 0).accessibilityLabel("Previous prompt")
                VStack(alignment: .leading, spacing: 3) {
                    let header = rounds[index].picks.isEmpty ? "No picks yet" : "\(rounds[index].source) · \(rounds[index].points) pts"
                    Text("\(header) · \(index + 1)/7 · \(rounds[index].prompt)")
                        .font(rounded(11)).lineLimit(2).foregroundStyle(Palette.ink.opacity(0.8))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            if rounds[index].picks.isEmpty {
                                Button("Refresh picks") { retry += 1 }.buttonStyle(.bordered)
                            }
                            ForEach(rounds[index].picks, id: \.self) { pick in
                                Text(pick).font(rounded(15, .bold)).fixedSize()
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(.white, in: Capsule())
                            }
                        }
                    }.id(index)
                }
                Button { index += 1 } label: {
                    Image(systemName: "chevron.right").frame(width: 32, height: 44)
                }.disabled(index == rounds.count - 1).accessibilityLabel("Next prompt")
            } else if failed {
                Text("Today’s mixed picks aren’t available.")
                Button("Retry") { failed = false; retry += 1 }.buttonStyle(.bordered)
            } else {
                ProgressView().controlSize(.small)
                Text("Looking up today’s mixed picks…")
            }
        }
        .font(rounded(13)).foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity).padding(.vertical, 5)
        .background(Color(red: 1, green: 0.91, blue: 0.94))
        .task(id: retry) {
            do {
                let loaded = try await DiveHints.load(DiveHints.day(), installation: model.tester.installID)
                try Task.checkCancellation()
                if rounds.isEmpty { model.diveRound = -1 }
                rounds = loaded
            } catch { if !Task.isCancelled { failed = true } }
        }
        .task(id: !rounds.isEmpty && !model.isLoading) {
            guard !rounds.isEmpty, !model.isLoading else { return }
            _ = try? await model.webView.callAsyncJavaScript(DiveHints.watch,
                arguments: ["prompts": rounds.map(\.prompt)], in: nil, contentWorld: .defaultClient)
        }
        .onChange(of: model.diveRound) { _, new in
            if rounds.indices.contains(new) { index = new }
        }
        .onDisappear {
            model.webView.evaluateJavaScript("globalThis.hintObserver?.disconnect(); void 0",
                in: nil, in: .defaultClient, completionHandler: nil)
        }
    }
}
#endif
