import SwiftUI

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

// MARK: - Drawing helpers (every doodle is drawn in a 100 × 100 box)

struct Pen {
    var ctx: GraphicsContext
    let ink = Palette.ink

    func shape(_ p: Path, _ fill: Color?, line: CGFloat = 2.6) {
        if let fill { ctx.fill(p, with: .color(fill)) }
        ctx.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
    }
    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ fill: Color?) {
        shape(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)), fill)
    }
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ fill: Color?, r: CGFloat = 5) {
        shape(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), fill)
    }
    func poly(_ pts: [(CGFloat, CGFloat)], _ fill: Color?, close: Bool = true) {
        var p = Path()
        p.addLines(pts.map { CGPoint(x: $0.0, y: $0.1) })
        if close { p.closeSubpath() }
        shape(p, fill)
    }
    func curve(_ a: (CGFloat, CGFloat), _ c: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), line: CGFloat = 2.6) {
        var p = Path()
        p.move(to: CGPoint(x: a.0, y: a.1))
        p.addQuadCurve(to: CGPoint(x: b.0, y: b.1), control: CGPoint(x: c.0, y: c.1))
        shape(p, nil, line: line)
    }
    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 2.4, _ color: Color? = nil) {
        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color ?? ink))
    }
    func face(_ x: CGFloat, _ y: CGFloat, gap: CGFloat = 7) {
        dot(x - gap, y); dot(x + gap, y)
        curve((x - 4, y + 4), (x, y + 9), (x + 4, y + 4), line: 2)
        dot(x - gap - 4, y + 5, 2.4, Palette.blush.opacity(0.7)); dot(x + gap + 4, y + 5, 2.4, Palette.blush.opacity(0.7))
    }
    func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ fill: Color) {
        poly((0..<10).map { i in
            let a = CGFloat(i) * .pi / 5 - .pi / 2, k = i % 2 == 0 ? r : r * 0.48
            return (x + cos(a) * k, y + sin(a) * k)
        }, fill)
    }
    func sparkle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        ctx.fill(Sparkle().path(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Palette.butter))
    }
    func bubble(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ fill: Color) {
        oval(x, y, w, w * 0.72, fill)
        poly([(x - w * 0.2, y + w * 0.32), (x - w * 0.34, y + w * 0.56), (x + w * 0.02, y + w * 0.35)], fill, close: false)
    }
}

// MARK: - Editions and sticker pictures

extension Stamp.Edition {
    var border: Color {
        switch self {
        case .starter: return Color(red: 1.0, green: 0.76, blue: 0.20)
        case .genZ: return Color(red: 0.70, green: 0.92, blue: 0.25)
        case .millennial: return Color(red: 1.0, green: 0.50, blue: 0.72)
        case .genAlpha: return Color(red: 0.56, green: 0.86, blue: 1.0)
        case .genX: return Color(red: 1.0, green: 0.60, blue: 0.24)
        case .boomer: return Color(red: 0.98, green: 0.84, blue: 0.30)
        case .oldInternet: return Color(red: 0.49, green: 0.90, blue: 0.60)
        }
    }
    var tagColor: Color {
        switch self {
        case .starter: return Color(red: 0.72, green: 0.46, blue: 0.02)
        case .genZ: return Color(red: 0.50, green: 0.30, blue: 0.85)
        case .millennial: return Color(red: 0.03, green: 0.54, blue: 0.56)
        case .genAlpha: return Color(red: 0.16, green: 0.42, blue: 0.80)
        case .genX: return Color(red: 0.78, green: 0.30, blue: 0.10)
        case .boomer: return Color(red: 0.60, green: 0.42, blue: 0.05)
        case .oldInternet: return Color(red: 0.10, green: 0.52, blue: 0.26)
        }
    }
}

/// A sticker's picture, or its silhouette while it's locked.
struct StickerImage: View {
    let stamp: Stamp
    var locked = false

    var body: some View {
        picture.resizable().renderingMode(locked ? .template : .original).scaledToFit()
            .foregroundStyle(Palette.ink.opacity(0.22))
    }

    private var picture: Image {
        #if canImport(UIKit)
        Image(uiImage: UIImage(named: "\(stamp.rawValue).png") ?? UIImage())
        #else
        Image(nsImage: NSImage(contentsOfFile: "MessagesExtension/Stickers/\(stamp.rawValue).png") ?? NSImage())
        #endif
    }
}

/// A rectangle with postage-stamp bites along its edges.
struct PerforatedRect: Shape {
    func path(in r: CGRect) -> Path {
        let nx = max(4, Int(r.width / 11)), ny = max(4, Int(r.height / 11))
        let dx = r.width / CGFloat(nx), dy = r.height / CGFloat(ny), bite = min(dx, dy) * 0.28
        var holes = Path()
        func hole(_ x: CGFloat, _ y: CGFloat) { holes.addEllipse(in: CGRect(x: x - bite, y: y - bite, width: bite * 2, height: bite * 2)) }
        for i in 0..<nx { hole(r.minX + (CGFloat(i) + 0.5) * dx, r.minY); hole(r.minX + (CGFloat(i) + 0.5) * dx, r.maxY) }
        for i in 0..<ny { hole(r.minX, r.minY + (CGFloat(i) + 0.5) * dy); hole(r.maxX, r.minY + (CGFloat(i) + 0.5) * dy) }
        return Path(r).subtracting(holes)
    }
}

// MARK: - A stamp, and a page of them

struct StampView: View {
    let stamp: Stamp
    var earned: Date?
    var width: CGFloat = 112

    static let aspect: CGFloat = 1.34

    var body: some View {
        let k = width / 112
        ZStack {
            if let earned {
                PerforatedRect().fill(.white).shadow(color: Palette.ink.opacity(0.25), radius: 2 * k, x: 1, y: 2 * k)
                RoundedRectangle(cornerRadius: 4 * k).fill(stamp.edition.border.opacity(0.18)).padding(7 * k)
                VStack(spacing: 2 * k) {
                    StickerImage(stamp: stamp)
                    Group {
                        if stamp.edition == .starter { Text("Starter") } else { Text(earned, format: .dateTime.month(.abbreviated).day().year()) }
                    }
                    .font(rounded(9.5 * k, .medium)).foregroundStyle(Palette.softInk)
                }
                .padding(9 * k)
            } else {
                PerforatedRect().stroke(Palette.ink.opacity(0.28), style: StrokeStyle(lineWidth: 1.3 * k, dash: [4 * k, 3 * k]))
                VStack(spacing: 3 * k) {
                    StickerImage(stamp: stamp, locked: true)
                    Text(stamp.title).font(rounded(12 * k, .heavy)).lineLimit(1).minimumScaleFactor(0.6).opacity(0.7)
                    Text(stamp.hint).font(rounded(10.5 * k, .medium)).opacity(0.75)
                        .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                }
                .padding(9 * k)
            }
        }
        .frame(width: width, height: width * Self.aspect)
        .foregroundStyle(Palette.ink)
        .rotationEffect(.degrees(earned == nil ? 0 : tilt))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(earned == nil ? "\(stamp.title), locked. \(stamp.hint)" : "\(stamp.title), earned")
    }

    /// Stuck in by hand: each one sits at its own slight angle.
    private var tilt: Double { [-3, 2, -1.5, 3][(Stamp.allCases.firstIndex(of: stamp) ?? 0) % 4] }
}

/// An edition's page of the album: cream paper with ruled specks, a doodled border and a page number.
struct StampPage: View {
    let edition: Stamp.Edition
    let earned: [Stamp: Date]
    var width: CGFloat = 350

    var body: some View {
        let stamps = edition.stamps
        let columns = min(3, stamps.count)
        let stampWidth = min(118, (width - 50) / 3)
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Text(edition.title).font(rounded(17, .heavy))
                Text("\(stamps.filter { earned[$0] != nil }.count)/\(stamps.count)").font(rounded(13, .bold)).foregroundStyle(Palette.softInk)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 14).padding(.vertical, 4)
            .background(Capsule().fill(edition.border.opacity(0.45)))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(stampWidth), spacing: 8), count: columns), spacing: 10) {
                ForEach(stamps) { StampView(stamp: $0, earned: earned[$0], width: stampWidth) }
            }
            Text("~ \(page) ~").font(rounded(13, .bold)).foregroundStyle(Palette.softInk)
        }
        .padding(.vertical, 22)
        .frame(width: width)
        .background(paper)
    }

    private var page: Int { (Stamp.Edition.allCases.firstIndex(of: edition) ?? 0) + 1 }

    private var paper: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(Color(red: 1.0, green: 0.975, blue: 0.91))
            Canvas { ctx, size in
                for i in 0..<240 {   // paper grain
                    let d = Double(i)
                    let x = (sin(d * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude * size.width
                    let y = (sin(d * 78.233) * 12543.123).truncatingRemainder(dividingBy: 1).magnitude * size.height
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.6, height: 1.6)), with: .color(Color(red: 0.6, green: 0.45, blue: 0.25).opacity(0.18)))
                }
            }
            LinearGradient(colors: [Palette.ink.opacity(0.14), .clear], startPoint: .leading, endPoint: UnitPoint(x: 0.07, y: 0.5))
            DoodleCard(fill: .clear, seed: Double(page) + 3, corner: 14)
            DoodleCard(fill: .clear, stroke: Palette.blush.opacity(0.55), seed: Double(page) + 8, corner: 10).padding(8)
            VStack {
                HStack { Sparkle().fill(Palette.butter).frame(width: 18, height: 18); Spacer(); Sparkle().fill(Palette.butter).frame(width: 18, height: 18) }
                Spacer()
                HStack { Sparkle().fill(Palette.mint).frame(width: 16, height: 16); Spacer(); Sparkle().fill(Palette.lavender).frame(width: 16, height: 16) }
            }
            .padding(14)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct StampBookTitle: View {
    let count: Int
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Stamp Book").font(rounded(26, .heavy))
                Text("\(count) of \(Stamp.allCases.count) stamps").font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
            }
            Spacer()
        }
    }
}

// MARK: - Unlocking

/// The moment a stamp lands: an ink splotch, the stamp thunking down, and its name.
struct StampUnlock: View {
    let stamp: Stamp
    var landed = true
    var size: CGFloat = 130

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                InkSplotch().fill(Palette.lavender.opacity(0.75))
                    .frame(width: size * 1.75, height: size * 1.75)
                    .scaleEffect(landed ? 1 : 0.2).opacity(landed ? 1 : 0)
                StampView(stamp: stamp, earned: Date(), width: size)
                    .rotationEffect(.degrees(landed ? -6 : 14))
                    .scaleEffect(landed ? 1 : 2.4).opacity(landed ? 1 : 0)
            }
            .frame(height: size * 1.5)
            Text("\(stamp.title): sticker unlocked!").font(rounded(17, .heavy)).foregroundStyle(Palette.ink)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(DoodleCard(fill: Palette.butter, seed: 5, corner: 18))
                .opacity(landed ? 1 : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("New stamp: \(stamp.title). Sticker unlocked.")
    }
}

struct InkSplotch: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), base = min(r.width, r.height) / 2
        for i in 0...72 {
            let a = Double(i) / 72 * 2 * .pi
            let k = base * (0.78 + 0.12 * sin(a * 7) + 0.08 * cos(a * 4 + 1))
            let pt = CGPoint(x: c.x + cos(a) * k, y: c.y + sin(a) * k)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        for (x, y, d) in [(0.06, 0.2, 0.06), (0.93, 0.3, 0.08), (0.85, 0.88, 0.05), (0.1, 0.85, 0.07)] {
            p.addEllipse(in: CGRect(x: r.minX + r.width * x, y: r.minY + r.height * y, width: r.width * d, height: r.width * d))
        }
        return p
    }
}

// MARK: - Stickers screen

/// Pick an edition, then a sticker. The app fills `grid` with Apple's sticker browser.
struct StickersPanel<Grid: View>: View {
    @Binding var edition: Stamp.Edition
    let earned: Set<Stamp>
    let back: () -> Void
    let openBook: () -> Void
    @ViewBuilder let grid: ([Stamp]) -> Grid

    var body: some View {
        let mine = edition.stamps.filter(earned.contains)
        let left = edition.stamps.count - mine.count
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Button(action: back) { Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold, design: .rounded)).padding(8) }
                    .accessibilityLabel("Back to games")
                Text("Stickers").font(rounded(20, .heavy))
                Spacer()
                Text("Tap, or hold and drop on a bubble").font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            // Seven editions don't fit across the drawer, so the tabs scroll.
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Stamp.Edition.allCases) { e in
                            Button { edition = e } label: {
                                Text(e.shortTitle).font(rounded(13, .heavy)).lineLimit(1)
                                    .padding(.vertical, 8).padding(.horizontal, 12)
                                    .background(Capsule().fill(e.border.opacity(e == edition ? 0.75 : 0.18)))
                                    .overlay(Capsule().stroke(Palette.ink.opacity(e == edition ? 0.7 : 0), lineWidth: 1.5))
                            }
                            .id(e)
                            .accessibilityAddTraits(e == edition ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 2)
                }
                .onAppear { proxy.scrollTo(edition, anchor: .center) }
            }
            if mine.isEmpty {
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    ForEach(edition.stamps.prefix(3)) { StickerImage(stamp: $0, locked: true).frame(maxWidth: 84, maxHeight: 84) }
                }
                Text("Earn this edition's stamps to unlock its stickers").font(rounded(13, .medium)).foregroundStyle(Palette.softInk)
                Spacer(minLength: 0)
            } else {
                grid(mine)
            }
            if left > 0 {
                Button(action: openBook) {
                    Text("🔒 \(left) more to unlock in the stamp book").font(rounded(13, .bold))
                        .padding(.vertical, 8).padding(.horizontal, 14)
                        .background(Capsule().fill(.white.opacity(0.8)))
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 12).padding(.vertical, 6)
        .foregroundStyle(Palette.ink)
    }
}
