import SwiftUI

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

/// One run through today's Pop Quiz. Lives on the model so it survives the drawer resizing.
@MainActor
final class QuizSession: ObservableObject {
    enum Phase: Equatable { case intro, levelIntro, problem, levelDone, done }

    let quiz: PopQuiz
    @Published var phase: Phase = .intro
    @Published var levelIndex = 0
    @Published var problemIndex = 0
    /// Answers so far, one list per level.
    @Published var answers: [[QuizAnswer]]
    @Published var extraCredit: [Bool]
    @Published var hallPassUsed = false
    @Published var streak = 0
    /// The answer just given, shown for a moment before the next problem.
    @Published var feedback: QuizAnswer?

    private var started = Date()
    private var pausedAt: Date?
    /// Whose save this is (the debug seats each keep their own).
    let player: String
    private let defaults: UserDefaults

    init(day: String, player: String = "", defaults: UserDefaults = .standard) {
        quiz = PopQuiz(day: day)
        self.player = player
        self.defaults = defaults
        answers = Array(repeating: [], count: quiz.levels.count)
        extraCredit = Array(repeating: false, count: quiz.levels.count)
        restore()
    }

    /// Picks up where today's quiz was left: the report card if it's finished.
    private func restore() {
        guard let s = QuizSave.load(day: quiz.day, player: player, defaults: defaults),
              s.answers.count == quiz.levels.count, s.extraCredit.count == quiz.levels.count else { return }
        answers = s.answers
        extraCredit = s.extraCredit
        hallPassUsed = s.hallPassUsed
        levelIndex = max(0, min(s.levelIndex, quiz.levels.count - 1))
        let done = answers[levelIndex].count
        if s.done {
            phase = .done
        } else if done >= quiz.levels[levelIndex].problems.count {
            phase = .levelDone
        } else if done > 0 {
            problemIndex = done
            startProblem()
        } else if levelIndex > 0 {
            phase = .levelIntro
        }
    }

    private func save() {
        QuizSave(day: quiz.day, answers: answers, extraCredit: extraCredit, hallPassUsed: hallPassUsed,
                 levelIndex: levelIndex, done: phase == .done).store(player: player, defaults: defaults)
        if phase == .done { QuizHistory.record(day: quiz.day, marks: QuizScore.marks(answers), player: player, defaults: defaults) }
    }

    /// Today's weighted grade, 0–100.
    var todayPercent: Double? { QuizGrade.percent(QuizScore.marks(answers)) }

    /// Your grades for this week (7) or this grading period (42), from the quizzes finished on this phone.
    func term(length: Int) -> QuizGrade.Term {
        QuizGrade.Term(days: QuizGrade.days(around: quiz.day, length: length),
                       grades: QuizHistory.load(player: player, defaults: defaults), today: quiz.day)
    }

    var level: QuizLevel { quiz.levels[levelIndex].level }
    var problem: QuizProblem { quiz.levels[levelIndex].problems[problemIndex] }
    var isBonus: Bool { level == .phd }

    var levelPoints: [Int] {
        quiz.levels.indices.map { i in
            let l = quiz.levels[i].level
            return QuizScore.levelPoints(l, answers[i], extraCredit: extraCredit[i])
        }
    }

    var total: Int { levelPoints.reduce(0, +) }

    /// Detention: extra credit was on and something was missed.
    func detention(_ i: Int) -> Bool { extraCredit[i] && answers[i].contains { !$0.right && !$0.hallPass } }
    /// For the stamps: extra credit doubled a class, or cost one.
    var extraCreditPaid: Bool { answers.indices.contains { extraCredit[$0] && answers[$0].count == PopQuiz.perLevel && !detention($0) } }
    var gotDetention: Bool { answers.indices.contains(where: detention) }

    var seconds: Double { (pausedAt ?? Date()).timeIntervalSince(started) }

    func pause() { if pausedAt == nil { pausedAt = Date() } }
    /// Off screen (back on the home screen): the clock stays stopped, even for a problem that starts meanwhile.
    private var hidden = false
    func hide() { hidden = true; pause() }
    func show(running: Bool) { hidden = false; if running { resume() } }
    func resume() {
        if let p = pausedAt { started = started.addingTimeInterval(Date().timeIntervalSince(p)) }
        pausedAt = nil
    }

    func begin() { phase = .levelIntro }

    func startLevel(extra: Bool) {
        extraCredit[levelIndex] = extra
        problemIndex = 0
        save()
        startProblem()
    }

    private func startProblem() {
        feedback = nil
        started = Date()
        pausedAt = hidden ? started : nil
        phase = .problem
    }

    func answer(_ given: String, right: Bool) {
        guard phase == .problem, feedback == nil else { return }
        let a = QuizAnswer(given: given, right: right, seconds: seconds)
        record(a)
    }

    func useHallPass() {
        guard phase == .problem, feedback == nil, !hallPassUsed, !isBonus else { return }
        hallPassUsed = true
        record(QuizAnswer(given: "pass", right: false, seconds: seconds, hallPass: true))
    }

    private func record(_ a: QuizAnswer) {
        answers[levelIndex].append(a)
        save()
        streak = a.right ? streak + 1 : (a.hallPass ? streak : 0)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { feedback = a }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(a.right ? 0.9 : 1.8))
            self.next()
        }
    }

    private func next() {
        if problemIndex + 1 < quiz.levels[levelIndex].problems.count {
            problemIndex += 1
            startProblem()
        } else {
            feedback = nil
            phase = .levelDone
        }
    }

    func nextLevel() {
        if levelIndex + 1 < quiz.levels.count {
            levelIndex += 1
            phase = .levelIntro
        } else {
            phase = .done
        }
        save()
    }

    /// The score to send to the chat.
    var capture: Capture {
        Capture(game: .popquiz, day: quiz.day, score: total, rounds: levelPoints,
                marks: QuizScore.marks(answers), guesses: QuizScore.guesses(answers))
    }

    /// What the pencil says right now.
    var pencilLine: String {
        if let f = feedback {
            if f.hallPass { return "Hall pass! Off you go 🎟️" }
            if f.right { return streak >= 3 ? "\(streak) in a row! 🔥" : ["Gold star!", "Nailed it!", "Teacher's pet!", "Big brain!"][problemIndex % 4] }
            return extraCredit[levelIndex] ? "Uh oh… detention 😬" : "Oof. It was \(problem.answerText)"
        }
        return ""
    }
}

// MARK: - Screen

struct PopQuizView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var session: QuizSession

    var body: some View {
        VStack(spacing: 0) {
            header
            if session.phase == .intro {
                PlayedSoFar(game: .popquiz, state: model.soFar(.popquiz), chatSize: model.chatSize, me: model.localID)
            }
            Group {
                switch session.phase {
                case .intro: QuizIntro(session: session)
                case .levelIntro: LevelIntro(session: session)
                case .problem: ProblemView(session: session)
                case .levelDone: LevelDone(session: session)
                case .done: ReportCard(model: model, session: session)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: session.phase)
        }
        .onChange(of: model.presentationStyle) { _, style in
            if style == .expanded { session.resume() } else { session.pause() }
        }
        .onAppear { session.show(running: model.presentationStyle == .expanded) }
        .onDisappear { session.hide() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button { model.goHome() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold, design: .rounded)).padding(8)
            }
            .accessibilityLabel("Back to games")
            Mascot(game: .popquiz, size: 34)
            Text("Pop Quiz").font(rounded(18, .heavy))
            Spacer(minLength: 4)
            if session.phase != .intro {
                QuizPill(text: "⭐ \(session.total.formatted())")
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(LinearGradient(colors: Game.popquiz.wash, startPoint: .leading, endPoint: .trailing))
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink.opacity(0.15)).frame(height: 1) }
    }
}

extension QuizLevel {
    var color: Color {
        switch self {
        case .kindergarten: return Palette.mint
        case .elementary: return Palette.sky
        case .middle: return Palette.butter
        case .high: return Palette.peach
        case .college: return Palette.blush
        case .phd: return Palette.lavender
        }
    }
}

struct QuizPill: View {
    var text: String
    var fill: Color = .white

    var body: some View {
        Text(text).font(rounded(13, .heavy))
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(fill, in: Capsule())
            .overlay(Capsule().stroke(Palette.ink.opacity(0.6), lineWidth: 1.8))
    }
}

/// A tilted label like a sticker slapped on a notebook.
struct QuizSticker: View {
    var text: String
    var fill: Color
    var size: CGFloat = 18
    var tilt: Double = -3

    var body: some View {
        Text(text).font(rounded(size, .black))
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Palette.ink, lineWidth: 2.2))
            .rotationEffect(.degrees(tilt))
    }
}

private struct BigButton: ButtonStyle {
    var fill: Color = Palette.ink
    var text: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(rounded(19, .black))
            .foregroundStyle(text)
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(fill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.ink, lineWidth: 2.2))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

/// A doodled tile you tap: answers, keypad keys, bubbles.
private struct TileStyle: ButtonStyle {
    var fill: Color = .white
    var height: CGFloat = 52
    var font: CGFloat = 20

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(rounded(font, .heavy))
            .foregroundStyle(Palette.ink)
            .multilineTextAlignment(.center)
            .lineLimit(2).minimumScaleFactor(0.6)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(DoodleCard(fill: fill, stroke: Palette.ink.opacity(0.8), seed: Double(font), corner: 16))
            .shadow(color: Palette.ink.opacity(0.18), radius: 0, x: 2, y: 3)
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

// MARK: Intro

private struct QuizIntro: View {
    @ObservedObject var session: QuizSession

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    Text(session.quiz.emoji).font(.system(size: 40))
                    QuizSticker(text: session.quiz.dayName, fill: Palette.mint, size: 22)
                    Text("Everyone in this chat gets the same quiz.\nClimb from Kindergarten to College, then try the PhD bonus.")
                        .font(rounded(14, .medium)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                }
                .padding(16).frame(maxWidth: .infinity)
                .background(DoodleCard(fill: .white.opacity(0.85), seed: 3))

                VStack(spacing: 8) {
                    ForEach(Array(session.quiz.levels.indices.reversed()), id: \.self) { i in
                        let l = session.quiz.levels[i].level
                        HStack(spacing: 12) {
                            Text(l.emoji).font(.system(size: 20))
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(l.color)).overlay(Circle().stroke(Palette.ink, lineWidth: 2))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(l.name).font(rounded(16, .heavy))
                                Text(l == .phd ? "1 brain-melter · worth 3×" : "3 problems · \(l.points) pts each + speed bonus")
                                    .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.ink.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("✨ **Extra credit**: before each class, go for 2× points. Miss one and it's detention: that class scores zero.")
                    Text("🎟️ **Hall pass**: skip one problem, once.")
                    Text("⚡ Answer fast for up to +50%.")
                }
                .font(rounded(13, .medium))
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(DoodleCard(fill: Palette.butter.opacity(0.35), seed: 5, corner: 18))

                Button("Ring the bell 🔔") { session.begin() }.buttonStyle(BigButton())
            }
            .padding(16)
        }
    }
}

// MARK: Before each class

private struct LevelIntro: View {
    @ObservedObject var session: QuizSession
    @State private var pop = false

    var body: some View {
        let l = session.level
        VStack(spacing: 18) {
            Spacer()
            Text(l.emoji).font(.system(size: 64)).scaleEffect(pop ? 1 : 0.4)
            QuizSticker(text: l.name, fill: l.color, size: 28, tilt: pop ? -4 : 8)
            if session.isBonus {
                Text("One last question. Worth \(l.points.formatted()) points, plus speed.\nNo hall passes in the PhD program.")
                    .font(rounded(15, .medium)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                Spacer()
                Button("Bring it on 🧠") { session.startLevel(extra: false) }.buttonStyle(BigButton())
            } else {
                Text("Go for extra credit? All 3 right doubles this class. One miss means detention.")
                    .font(rounded(15, .medium)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                Spacer()
                Button("✨ Extra credit (2×)") { session.startLevel(extra: true) }.buttonStyle(BigButton(fill: Palette.butter, text: Palette.ink))
                Button("Play it safe") { session.startLevel(extra: false) }.buttonStyle(BigButton(fill: .white, text: Palette.ink))
            }
        }
        .padding(20)
        .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) { pop = true } }
        .id(session.levelIndex)
    }
}

// MARK: A problem

private struct ProblemView: View {
    @ObservedObject var session: QuizSession

    var body: some View {
        let p = session.problem
        VStack(spacing: 10) {
            HStack {
                QuizSticker(text: "\(session.level.emoji) \(session.level.name)", fill: session.level.color, size: 15)
                if session.extraCredit[session.levelIndex] { QuizPill(text: "✨ 2×", fill: Palette.butter) }
                Spacer()
                if session.streak >= 2 { QuizPill(text: "🔥 \(session.streak)") }
                TimerPill(session: session)
            }
            ProgressDots(session: session)

            VStack(spacing: 8) {
                Text("\(p.format) · \(session.isBonus ? "bonus" : "problem \(session.problemIndex + 1) of 3")".uppercased())
                    .font(rounded(11, .heavy)).tracking(1).foregroundStyle(Palette.softInk)
                Text(p.prompt).font(rounded(promptSize(p), .heavy)).multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                if let d = p.detail {
                    Text(d).font(rounded(14, .semibold)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                }
            }
            .padding(16).frame(maxWidth: .infinity)
            .background(NotebookPaper())

            ZStack {
                AnswerArea(session: session, problem: p)
                    .id("\(session.levelIndex)-\(session.problemIndex)")
                    .disabled(session.feedback != nil)
                if let f = session.feedback { FeedbackBadge(answer: f, points: f.right ? QuizScore.points(level: session.level, seconds: f.seconds) : 0) }
            }
            .frame(maxHeight: .infinity, alignment: .top)

            HStack(spacing: 10) {
                Mascot(game: .popquiz, size: 40)
                    .environment(\.mascotMood, mood)
                Text(session.pencilLine.isEmpty ? "You've got this." : session.pencilLine)
                    .font(rounded(14, .bold)).lineLimit(2)
                Spacer()
                if !session.hallPassUsed && !session.isBonus {
                    Button("🎟️ Hall pass") { session.useHallPass() }
                        .font(rounded(13, .heavy)).foregroundStyle(Palette.ink)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(.white, in: Capsule()).overlay(Capsule().stroke(Palette.ink.opacity(0.6), lineWidth: 1.8))
                }
            }
        }
        .padding(14)
    }

    private var mood: MascotMood {
        guard let f = session.feedback else { return .focused }
        return f.right ? .starry : f.hallPass ? .smug : .dizzy
    }

    private func promptSize(_ p: QuizProblem) -> CGFloat {
        if case .number = p.kind, p.prompt.count < 22 { return 34 }
        return p.prompt.count < 40 ? 22 : 18
    }
}

/// Ruled notebook paper with a red margin line.
private struct NotebookPaper: View {
    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white)
            GeometryReader { geo in
                Path { p in
                    var y: CGFloat = 30
                    while y < geo.size.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: geo.size.width, y: y)); y += 26 }
                }
                .stroke(Palette.sky.opacity(0.45), lineWidth: 1.2)
                Path { p in p.move(to: CGPoint(x: 26, y: 0)); p.addLine(to: CGPoint(x: 26, y: geo.size.height)) }
                    .stroke(Palette.blush.opacity(0.6), lineWidth: 1.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            DoodleCard(fill: .clear, stroke: Palette.ink.opacity(0.8), seed: 9, corner: 20)
        }
    }
}

private struct TimerPill: View {
    @ObservedObject var session: QuizSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            let s = session.feedback?.seconds ?? session.seconds
            let bonus = Int((max(0, min(1, (24 - s) / 20)) * 50).rounded())
            QuizPill(text: bonus > 0 ? "⚡ +\(bonus)%" : "⏱️ \(Int(s))s", fill: bonus > 25 ? Palette.mint : bonus > 0 ? Palette.butter : .white)
        }
    }
}

private struct ProgressDots: View {
    @ObservedObject var session: QuizSession

    var body: some View {
        HStack(spacing: 5) {
            ForEach(session.quiz.levels.indices, id: \.self) { i in
                let l = session.quiz.levels[i].level
                Capsule()
                    .fill(i < session.levelIndex ? l.color : i == session.levelIndex ? l.color.opacity(0.55) : .white)
                    .overlay(Capsule().stroke(Palette.ink.opacity(0.7), lineWidth: 1.6))
                    .frame(height: 9)
                    .frame(maxWidth: l == .phd ? 30 : .infinity)
            }
        }
    }
}

private struct FeedbackBadge: View {
    var answer: QuizAnswer
    var points: Int

    var body: some View {
        Text(answer.hallPass ? "🎟️ skipped" : answer.right ? "✓ +\(points)" : "✗ nope")
            .font(rounded(30, .black))
            .padding(.horizontal, 22).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 18).fill(answer.right ? Palette.mint : answer.hallPass ? Palette.butter : Palette.blush))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.ink, lineWidth: 2.5))
            .rotationEffect(.degrees(answer.right ? -6 : 5))
            .transition(.scale(scale: 0.3).combined(with: .opacity))
            .padding(.top, 30)
    }
}

// MARK: Answer inputs

private struct AnswerArea: View {
    @ObservedObject var session: QuizSession
    let problem: QuizProblem

    var body: some View {
        switch problem.kind {
        case .pick(let options, let answer):
            PickInput(options: options, answer: answer, fixIt: problem.format == "Fix It") { session.answer($0, right: $1) }
        case .pop(let items, let correct):
            PopInput(items: items, correct: correct) { session.answer($0, right: $1) }
        case .order(let items):
            OrderInput(items: items, seed: "\(session.quiz.day)|\(problem.prompt)|\(problem.detail ?? "")", joiner: problem.format == "Unscramble" ? "" : " ") { session.answer($0, right: $1) }
        case .number(let n):
            NumberInput(answer: n) { session.answer($0, right: $1) }
        }
    }
}

private struct PickInput: View {
    let options: [String]
    let answer: Int
    var fixIt = false
    let done: (String, Bool) -> Void

    var body: some View {
        if fixIt {
            // Tap the wrong word in the sentence.
            FlowLayout(spacing: 8) {
                ForEach(options.indices, id: \.self) { i in
                    Button(options[i]) { done(options[i], i == answer) }
                        .buttonStyle(TileStyle(height: 46, font: 19)).fixedSize()
                }
            }
            .padding(.top, 6)
        } else {
            let long = options.contains { $0.count > 14 } || options.count == 2
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: long ? 1 : 2), spacing: 10) {
                ForEach(options.indices, id: \.self) { i in
                    Button(options[i]) { done(options[i], i == answer) }
                        .buttonStyle(TileStyle(height: long ? 48 : 60, font: long ? 17 : 21))
                }
            }
        }
    }
}

private struct PopInput: View {
    let items: [String]
    let correct: Set<Int>
    let done: (String, Bool) -> Void
    @State private var popped: Set<Int> = []

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(items.indices, id: \.self) { i in
                    let on = popped.contains(i)
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) {
                            if on { popped.remove(i) } else { popped.insert(i) }
                        }
                    } label: {
                        Text(items[i]).font(rounded(items[i].count > 6 ? 15 : 22, .black)).foregroundStyle(Palette.ink)
                            .lineLimit(1).minimumScaleFactor(0.6).padding(6)
                            .frame(width: 84, height: 84)
                            .background(Circle().fill(on ? Palette.mint : .white))
                            .overlay(Circle().stroke(Palette.ink.opacity(0.85), lineWidth: 2.4))
                            .overlay(alignment: .topTrailing) { if on { Text("💥").font(.system(size: 18)) } }
                            .scaleEffect(on ? 0.9 : 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            Button("Done popping ✓") {
                done(popped.sorted().map { items[$0] }.joined(separator: ","), popped == correct)
            }
            .buttonStyle(BigButton(fill: Palette.mint, text: Palette.ink))
        }
    }
}

private struct OrderInput: View {
    let items: [String]
    let seed: String
    var joiner = " "
    let done: (String, Bool) -> Void
    @State private var placed: [Int] = []   // indexes into `shuffled`

    private var shuffled: [String] {
        var r = SeededRandom(seed: seed)
        var s = r.shuffled(items)
        if s == items, s.count > 1 { s.swapAt(0, 1) }
        return s
    }

    var body: some View {
        let tiles = shuffled
        VStack(spacing: 14) {
            // Your line so far: tap a tile to send it back.
            FlowLayout(spacing: 8) {
                ForEach(0..<items.count, id: \.self) { slot in
                    if slot < placed.count {
                        Button(tiles[placed[slot]]) { _ = withAnimation { placed.remove(at: slot) } }
                            .buttonStyle(TileStyle(fill: Palette.butter.opacity(0.7), height: 44, font: 17)).fixedSize()
                    } else {
                        RoundedRectangle(cornerRadius: 14).strokeBorder(Palette.ink.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                            .frame(width: 44, height: 44)
                    }
                }
            }
            FlowLayout(spacing: 8) {
                ForEach(tiles.indices, id: \.self) { i in
                    Button(tiles[i]) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { placed.append(i) }
                        if placed.count == items.count {
                            let line = placed.map { tiles[$0] }
                            done(line.joined(separator: joiner), line == items)
                        }
                    }
                    .buttonStyle(TileStyle(height: 48, font: 19)).fixedSize()
                    .opacity(placed.contains(i) ? 0.15 : 1)
                    .disabled(placed.contains(i))
                }
            }
        }
    }
}

private struct NumberInput: View {
    let answer: Int
    let done: (String, Bool) -> Void
    @State private var typed = ""

    var body: some View {
        VStack(spacing: 8) {
            Text(typed.isEmpty ? "?" : typed)
                .font(rounded(32, .black)).foregroundStyle(typed.isEmpty ? Palette.softInk : Palette.ink)
                .frame(width: 170, height: 54)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 1, green: 0.98, blue: 0.92)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.ink, lineWidth: 2.5))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(["1", "2", "3", "⌫", "4", "5", "6", "±", "7", "8", "9", "0"], id: \.self) { key in
                    Button(key) { tap(key) }.buttonStyle(TileStyle(height: 46, font: 21))
                }
            }
            Button("Check ✓") { done(typed, Int(typed) == answer) }
                .buttonStyle(BigButton(fill: Palette.mint, text: Palette.ink))
                .disabled(Int(typed) == nil)
                .opacity(Int(typed) == nil ? 0.5 : 1)
        }
    }

    private func tap(_ key: String) {
        switch key {
        case "⌫": if !typed.isEmpty { typed.removeLast() }
        case "±": typed = typed.hasPrefix("-") ? String(typed.dropFirst()) : "-" + typed
        default: if typed.count < 7 { typed += key }
        }
    }
}

/// Lays children out left to right, wrapping onto new lines, centred.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal.width ?? 320, subviews)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(bounds.width, subviews) {
            var x = bounds.minX + (bounds.width - row.width) / 2
            for i in row.items {
                let size = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(_ maxWidth: CGFloat, _ subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for i in subviews.indices {
            let size = subviews[i].sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].items.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > maxWidth, !rows[rows.count - 1].items.isEmpty {
                rows.append(Row())
            }
            let w = rows[rows.count - 1].items.isEmpty ? size.width : size.width + spacing
            rows[rows.count - 1].items.append(i)
            rows[rows.count - 1].width += w
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}

// MARK: After each class

private struct LevelDone: View {
    @ObservedObject var session: QuizSession
    @State private var stamp = false

    var body: some View {
        let i = session.levelIndex
        let a = session.answers[i]
        let grade = session.isBonus ? (a.first?.right == true ? "★" : "·") : String(QuizScore.grade(a))
        VStack(spacing: 16) {
            Spacer()
            Text(session.quiz.levels[i].level.name).font(rounded(22, .heavy))
            Text(grade == "·" ? "✗" : grade)
                .font(rounded(90, .black)).foregroundStyle(grade == "A" || grade == "★" ? Palette.blush : Palette.ink)
                .frame(width: 150, height: 150)
                .background(Circle().fill(.white)).overlay(Circle().stroke(Palette.ink, lineWidth: 3))
                .rotationEffect(.degrees(stamp ? -10 : 30)).scaleEffect(stamp ? 1 : 2.2).opacity(stamp ? 1 : 0)
            if session.detention(i) {
                QuizSticker(text: "🚨 DETENTION · 0 pts", fill: Palette.blush, size: 18)
            } else {
                Text("+\(session.levelPoints[i].formatted()) points\(session.extraCredit[i] ? " (2× extra credit!)" : "")")
                    .font(rounded(18, .heavy))
            }
            Text(session.isBonus ? "That's the bell! Let's see your report card." : i + 1 < session.quiz.levels.count ? "Next up: \(session.quiz.levels[i + 1].level.name)" : "")
                .font(rounded(14, .medium)).foregroundStyle(Palette.softInk)
            Spacer()
            Button(session.isBonus ? "Report card 📋" : "Next class →") { session.nextLevel() }.buttonStyle(BigButton())
        }
        .padding(20)
        .onAppear { withAnimation(.spring(response: 0.4, dampingFraction: 0.45)) { stamp = true } }
        .id(i)
    }
}

// MARK: Report card

private struct ReportCard: View {
    @ObservedObject var model: AppModel
    @ObservedObject var session: QuizSession
    @State private var showPeriod = false

    var body: some View {
        let marks = Array(QuizScore.marks(session.answers))
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Report Card").font(rounded(26, .black))
                        Text("\(session.quiz.dayName) · \(Game.shortDay(session.quiz.day))").font(rounded(13, .semibold)).foregroundStyle(Palette.softInk)
                    }
                    Spacer()
                    BouncyMascot(game: .popquiz, size: 70)
                }
                VStack(spacing: 0) {
                    ForEach(session.quiz.levels.indices, id: \.self) { i in
                        let l = session.quiz.levels[i].level
                        HStack {
                            Text("\(l.emoji) \(l.name)").font(rounded(16, .bold))
                            if session.detention(i) { Text("detention").font(rounded(11, .heavy)).foregroundStyle(Palette.blush) }
                            else if session.extraCredit[i] { Text("2×").font(rounded(11, .heavy)).foregroundStyle(Palette.softInk) }
                            Spacer()
                            Text("\(session.levelPoints[i].formatted())").font(rounded(14, .semibold)).foregroundStyle(Palette.softInk)
                            Text(i < marks.count ? String(marks[i]) : "–")
                                .font(rounded(24, .black)).foregroundStyle(i < marks.count && "A★".contains(marks[i]) ? Palette.blush : Palette.ink)
                                .frame(width: 40)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        if i < session.quiz.levels.count - 1 { Rectangle().fill(Palette.sky.opacity(0.5)).frame(height: 1.2) }
                    }
                }
                .background(NotebookPaper())

                HStack {
                    Text("Total").font(rounded(20, .heavy))
                    Spacer()
                    Text("\(session.total.formatted()) pts").font(rounded(28, .black))
                }
                .padding(.horizontal, 6)
                if let pct = session.todayPercent {
                    Text("Today's grade: **\(QuizGrade.letter(pct))** · \(Int(pct.rounded()))%")
                        .font(rounded(15, .semibold)).foregroundStyle(Palette.ink)
                }

                let week = session.term(length: 7)
                TermCard(title: "This Week", subtitle: "Week of \(Game.shortDay(week.days[0]))", term: week, weekly: true)
                let period = QuizGrade.period(of: session.quiz.day)
                Button(showPeriod ? "Hide grading period" : "📚 Grading period \(period) report card") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showPeriod.toggle() }
                }
                .font(rounded(14, .bold)).foregroundStyle(Palette.ink)
                if showPeriod {
                    let term = session.term(length: 42)
                    TermCard(title: "Grading Period \(period)",
                             subtitle: "6 weeks · \(Game.shortDay(term.days[0])) – \(Game.shortDay(term.days[term.days.count - 1]))",
                             term: term, weekly: false)
                }

                if model.captured == nil, model.hasPlayedThisGame || model.playedToday(.popquiz) != nil {
                    Text("Sent! Answers stay hidden until everyone hands theirs in 🙈")
                        .font(rounded(14, .semibold)).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                } else {
                    Button("Hand it in 📤") {
                        model.newStamps += model.stampBook.handedIn(doubled: session.extraCreditPaid, detention: session.gotDetention)
                        model.send(model.captured ?? session.capture)
                    }
                        .buttonStyle(BigButton(fill: Palette.blush, text: Palette.ink))
                    Text("Your answers stay hidden until everyone in the chat has played.")
                        .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                }
            }
            .padding(16)
        }
        .onAppear { if model.playedToday(.popquiz) == nil { model.captured = session.capture } }
    }
}

/// A week's or a grading period's report card: GPA on a 4.0 scale with + and −.
private struct TermCard: View {
    var title: String
    var subtitle: String
    var term: QuizGrade.Term
    var weekly: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(rounded(20, .black))
                    Text(subtitle).font(rounded(12, .semibold)).foregroundStyle(Palette.softInk)
                }
                Spacer()
                if let g = term.gpa {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(QuizGrade.letter(gpa: g)).font(rounded(26, .black)).foregroundStyle(Palette.blush)
                        Text("\(QuizGrade.format(g)) GPA").font(rounded(12, .bold)).foregroundStyle(Palette.softInk)
                    }
                }
            }
            if weekly {
                HStack(spacing: 5) {
                    ForEach(Array(term.days.enumerated()), id: \.offset) { i, d in
                        VStack(spacing: 2) {
                            Text(["M", "T", "W", "T", "F", "S", "S"][i % 7]).font(rounded(11, .bold)).foregroundStyle(Palette.softInk)
                            Text(cell(d)).font(rounded(14, .heavy)).minimumScaleFactor(0.6).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.8)))
                    }
                }
            } else {
                let rows = term.bySubject
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack {
                        Text(row.subject).font(rounded(15, .bold))
                        Spacer()
                        Text(QuizGrade.format(row.gpa)).font(rounded(13, .semibold)).foregroundStyle(Palette.softInk)
                        Text(QuizGrade.letter(gpa: row.gpa)).font(rounded(18, .black)).frame(width: 36)
                    }
                }
                if let best = rows.first {
                    Text("⭐ Best subject: \(best.subject)").font(rounded(14, .bold))
                } else {
                    Text("Finish a quiz to start your grades.").font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
                }
            }
            Text("\(term.present) day\(term.present == 1 ? "" : "s") present" + (term.absent > 0 ? " · \(term.absent) absent (an absence counts as an F)" : ""))
                .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
        }
        .padding(14)
        .background(DoodleCard(fill: Palette.butter.opacity(0.3), seed: 6, corner: 18))
    }

    /// A day's letter, ✗ for an absence, or – for a day still to come.
    private func cell(_ d: String) -> String {
        if let pct = term.grades[d].flatMap(QuizGrade.percent) { return QuizGrade.letter(pct) }
        return term.counted.contains { $0.day == d } ? "✗" : "–"
    }
}
