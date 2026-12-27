import SwiftUI
import UIKit

// MARK: - Card picture

@MainActor private var cardCache: [Int: UIImage] = [:]

/// A whole card: the frame for its tier and pack, its own picture, and its words. `line` names who
/// owes it once it's been played.
@MainActor func cardImage(_ id: Int, line: String? = nil) -> UIImage {
    if line == nil, let cached = cardCache[id] { return cached }
    let image = drawCard(id, line: line)
    if line == nil { cardCache[id] = image }
    return image
}

private func drawCard(_ id: Int, line: String?) -> UIImage {
    let card = Card.deck[id]
    let size = CGSize(width: 380, height: 528)
    let ink = UIColor(red: 0.31, green: 0.22, blue: 0.38, alpha: 1)
    let plum = UIColor(red: 0.49, green: 0.40, blue: 0.56, alpha: 1)
    let muted = UIColor(red: 0.55, green: 0.48, blue: 0.58, alpha: 1)
    let options: NSStringDrawingOptions = [.usesLineFragmentOrigin]

    func face(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return UIFont(descriptor: base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor, size: size)
    }
    /// Centers the words in the box, shrinking them until they fit the lines allowed.
    func text(_ string: String, _ box: CGRect, _ start: CGFloat, _ weight: UIFont.Weight, _ color: UIColor, lines: Int = 1, smallest: CGFloat = 12, align: NSTextAlignment = .center) {
        let room = CGSize(width: box.width, height: .greatestFiniteMagnitude)
        var font = face(start, weight)
        while font.pointSize > smallest {
            let h = (string as NSString).boundingRect(with: room, options: options, attributes: [.font: font], context: nil).height
            if h <= min(font.lineHeight * CGFloat(lines) + 1, box.height) { break }
            font = face(font.pointSize - 0.5, weight)
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = align
        let value = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: paragraph])
        let h = ceil(value.boundingRect(with: room, options: options, context: nil).height)
        value.draw(with: CGRect(x: box.minX, y: box.midY - h / 2, width: box.width, height: h), options: options, context: nil)
    }

    let format = UIGraphicsImageRendererFormat.default()
    format.scale = 2
    return UIGraphicsImageRenderer(size: size, format: format).image { context in
        UIImage(named: "CardFrame\(card.tier)\(card.remote ? "Remote" : "Inperson")")?.draw(in: CGRect(origin: .zero, size: size))
        let window = CGRect(x: 21, y: 76, width: 338, height: 210)
        // The picture's edge is the club's shaky pencil line, traced twice like every doodle card.
        let edge = UIBezierPath(cgPath: WobblyRect(corner: 19, seed: Double(id)).path(in: window).cgPath)
        context.cgContext.saveGState()
        edge.addClip()
        UIImage(named: "Scene\(id)")?.draw(in: window)
        context.cgContext.restoreGState()
        ink.withAlphaComponent(0.8).setStroke()
        edge.lineWidth = 2.2
        edge.stroke()
        let second = UIBezierPath(cgPath: WobblyRect(corner: 19, seed: Double(id) + 2.3).path(in: window).cgPath)
        ink.withAlphaComponent(0.35).setStroke()
        second.lineWidth = 1.2
        second.stroke()
        text(card.title, CGRect(x: 46, y: 28, width: 288, height: 46), 25, .heavy, ink, smallest: 17)
        text(String(format: "#%03d", id + 1), CGRect(x: 270, y: 293, width: 80, height: 28), 15, .bold, muted, align: .right)
        text(line ?? (card.reply ? "Reply to a card" : "A friend owes you"), CGRect(x: 30, y: 333, width: 320, height: 38), 18, .bold, plum)
        text(card.task, CGRect(x: 42, y: 379, width: 296, height: 74), 18, .heavy, ink, lines: 3)
        text("Daily Doodle Club", CGRect(x: 95, y: 467, width: 190, height: 28), 12, .bold, ink, smallest: 10)
    }
}

// MARK: - Tilting card

/// A card that tilts and shines as you drag it. Rares get a foil picture, legendaries a full foil.
struct FoilCard: View {
    let id: Int
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var tilt = CGSize.zero
    private var tier: Int { Card.deck[id].tier }
    private var colors: [Color] {
        guard tier == 2 else { return [.clear, .cyan, .purple, .pink, .yellow, .clear] }
        return [[.clear, .cyan, .white, .clear], [.clear, .orange, .yellow, .white, .clear],
                [.clear, .yellow, .white, .orange, .clear], [.clear, .indigo, .mint, .white, .clear]][id % 4]
    }

    var body: some View {
        Image(uiImage: cardImage(id)).resizable().scaledToFit()
            .overlay {
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    let center = 0.5 + tilt.width / 170
                    let rare = tier == 1
                    LinearGradient(colors: colors, startPoint: UnitPoint(x: center - 0.35, y: 0.36),
                                   endPoint: UnitPoint(x: center + 0.35, y: 0.65))
                        .opacity(tier == 0 ? 0.035 : 0.12 + abs(tilt.width) / 420)
                        .blendMode(.screen)
                        .frame(width: rare ? w * 0.88 : w * 0.96, height: rare ? h * 0.39 : h * 0.96)
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .position(x: w * 0.5, y: h * (rare ? 0.343 : 0.50))
                }.allowsHitTesting(false)
            }
            .rotation3DEffect(.degrees(reduce ? 0 : tilt.width / 6), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(reduce ? 0 : -tilt.height / 8), axis: (x: 1, y: 0, z: 0))
            .simultaneousGesture(DragGesture(minimumDistance: 6).onChanged { drag in
                tilt = CGSize(width: max(-78, min(78, drag.translation.width)), height: max(-64, min(64, drag.translation.height)))
            }.onEnded { _ in withAnimation(reduce ? nil : .easeOut(duration: 0.26)) { tilt = .zero } })
    }
}

// MARK: - Bubble picture

/// The picture inside a card's bubble: the card, and what's happening with it.
enum CardBubble {
    static let wash = [Color(red: 1.00, green: 0.95, blue: 0.80), Color(red: 0.90, green: 0.86, blue: 1.00)]

    @MainActor
    static func image(_ play: CardPlay) -> UIImage? {
        let renderer = ImageRenderer(content: BubbleView(play: play))
        renderer.scale = 2
        return renderer.uiImage
    }

    struct BubbleView: View {
        let play: CardPlay
        private func type(_ size: CGFloat, _ weight: Font.Weight) -> Font { .system(size: size, weight: weight, design: .rounded) }

        var body: some View {
            ZStack {
                LinearGradient(colors: CardBubble.wash, startPoint: .topLeading, endPoint: .bottomTrailing)
                FloatingBits(phase: Double(play.card), count: 12)
                HStack(spacing: 20) {
                    Image(uiImage: cardImage(!play.done && play.reply != nil ? play.reply! : play.card)).resizable().scaledToFit()
                        .frame(height: 364).rotationEffect(.degrees(-2))
                    VStack(alignment: .leading, spacing: 10) {
                        Text(play.done || play.reply != nil ? play.headline : play.line)
                            .font(type(32, .heavy)).lineLimit(3).minimumScaleFactor(0.6)
                        Text(!play.done && play.reply != nil ? Card.deck[play.reply!].task : Card.deck[play.card].task)
                            .font(type(23, .semibold)).foregroundStyle(Palette.softInk).lineLimit(5).minimumScaleFactor(0.7)
                        Text(play.done ? "Done ✓" : "Tap when it's done")
                            .font(type(20, .heavy)).padding(.vertical, 8).padding(.horizontal, 14)
                            .background(play.done ? Palette.mint : Palette.butter, in: Capsule())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 20)
            }
            .foregroundStyle(Palette.ink)
            .frame(width: 600, height: 400)
            .environment(\.colorScheme, .light)
        }
    }
}

// MARK: - A tapped card

struct CardScreen: View {
    @ObservedObject var model: AppModel

    var body: some View {
        if let play = model.cardPlay {
            let mine = play.isMine(model.localID)
            ZStack {
                ScrollView {
                    VStack(spacing: 14) {
                        Text(play.headline).font(.title2.weight(.heavy)).multilineTextAlignment(.center)
                        Image(uiImage: cardImage(play.card, line: play.line)).resizable().scaledToFit()
                            .frame(maxWidth: 270)
                            .accessibilityLabel("\(Card.deck[play.card].title). \(play.line) \(Card.deck[play.card].task)")
                        if let reply = play.reply, !play.done {
                            VStack(spacing: 4) {
                                Text("\(play.to) played \(Card.deck[reply].title)").font(.subheadline.bold())
                                Text(Card.deck[reply].task).font(.subheadline)
                            }
                            .multilineTextAlignment(.center).padding(12)
                            .background(DoodleCard(fill: .white.opacity(0.75), seed: 6, corner: 16))
                        }
                        if !play.done {
                            Button { model.sendCard(play.finished(), nil) } label: {
                                Label(mine ? "\(play.to) did it" : "I'm \(play.to), I did it", systemImage: "checkmark.circle.fill")
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .buttonStyle(PillStyle(fill: Palette.mint))
                            .accessibilityIdentifier("cardDone")
                            Text(mine ? "Tap this once \(play.to) has done it, or let \(play.to) tap it."
                                      : "No rush, and it's fine to say no.")
                                .font(.footnote).foregroundStyle(Palette.softInk).multilineTextAlignment(.center)
                            if !mine { replies(play) }
                        }
                        Button { model.goHome() } label: { Label("Daily games", systemImage: "sparkles") }
                            .buttonStyle(PillStyle(fill: Palette.butter))
                    }
                    .padding(16).frame(maxWidth: 520).frame(maxWidth: .infinity)
                }
                if play.done { Confetti().allowsHitTesting(false) }
            }
            .fontDesign(.rounded)
        }
    }

    /// Reply cards from your own collection that you haven't used yet.
    @ViewBuilder private func replies(_ play: CardPlay) -> some View {
        let ready = model.clubStore.map { WeeklyPrizes(chat: $0.chatKey).unplayedReplies } ?? []
        if play.reply == nil, model.earnsStamps, !ready.isEmpty {
            Text("Or answer with a reply card").font(.subheadline.bold())
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(ready, id: \.self) { id in
                    Button { model.sendCard(play.replying(id), id) } label: {
                        Image(uiImage: cardImage(id)).resizable().scaledToFit()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reply with \(Card.deck[id].title). \(Card.deck[id].task)")
                }
            }
        }
    }
}
