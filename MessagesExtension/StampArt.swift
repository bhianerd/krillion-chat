import SwiftUI

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

// MARK: - Drawing helpers (every doodle is drawn in a 100 × 100 box)

private struct Pen {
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

/// One stamp's doodle.
struct StampDoodle: View {
    let stamp: Stamp

    var body: some View {
        Canvas { context, size in
            var ctx = context
            ctx.scaleBy(x: size.width / 100, y: size.height / 100)
            draw(Pen(ctx: ctx))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func draw(_ p: Pen) {
        let white = Color.white, red = Palette.blush, yellow = Palette.butter, mint = Palette.mint
        let sky = Palette.sky, purple = Palette.lavender, peach = Palette.peach
        let brown = Color(red: 0.72, green: 0.53, blue: 0.42)
        switch stamp {
        case .firstSplash:
            for (x, y) in [(22.0, 40.0), (78, 40), (34, 22), (66, 22)] as [(CGFloat, CGFloat)] { p.oval(x, y, 9, 13, sky) }
            var d = Path()
            d.move(to: CGPoint(x: 50, y: 20))
            d.addCurve(to: CGPoint(x: 50, y: 76), control1: CGPoint(x: 88, y: 60), control2: CGPoint(x: 70, y: 76))
            d.addCurve(to: CGPoint(x: 50, y: 20), control1: CGPoint(x: 30, y: 76), control2: CGPoint(x: 12, y: 60))
            p.shape(d, sky)
            p.face(50, 54)
            for y in [80, 89] as [CGFloat] { p.curve((14, y), (32, y - 9), (50, y)); p.curve((50, y), (68, y + 9), (86, y)) }
        case .hatTrick:
            p.box(30, 24, 40, 48, purple)
            p.box(30, 58, 40, 10, red, r: 1)
            p.oval(50, 74, 70, 16, purple)
            p.face(50, 42)
            p.sparkle(18, 30, 9); p.sparkle(82, 26, 11); p.sparkle(84, 54, 7); p.star(50, 13, 8, yellow)
        case .weeklyRegular:
            p.box(18, 22, 64, 62, white, r: 8)
            p.box(18, 22, 64, 17, red, r: 8)
            for x in [34, 66] as [CGFloat] { p.box(x - 3, 14, 6, 15, yellow, r: 3) }
            for i in 0..<7 {
                let x = 29 + CGFloat(i % 4) * 14, y = i < 4 ? 51 : 67 as CGFloat
                p.star(x, y, 6, yellow)
            }
        case .clubChampion:
            p.poly([(18, 72), (14, 34), (34, 52), (50, 22), (66, 52), (86, 34), (82, 72)], yellow)
            p.box(18, 70, 64, 12, peach, r: 4)
            for (x, y, c) in [(14, 32, red), (50, 20, mint), (86, 32, sky)] as [(CGFloat, CGFloat, Color)] { p.oval(x, y, 10, 10, c) }
            p.face(50, 58)
        case .tripleThreat:
            p.curve((24, 62), (50, -14), (76, 62), line: 1.6)
            p.oval(26, 46, 27, 27, red); p.face(26, 44, gap: 5)
            p.oval(50, 24, 27, 27, sky); p.face(50, 22, gap: 5)
            p.oval(74, 46, 27, 27, peach); p.face(74, 44, gap: 5)
            p.curve((34, 92), (12, 84), (20, 70)); p.curve((66, 92), (88, 84), (80, 70))
            p.oval(50, 86, 26, 22, yellow); p.face(50, 84, gap: 5)
        case .globetrotter:
            p.curve((42, 72), (36, 84), (30, 90)); p.curve((58, 72), (62, 84), (72, 86))
            p.oval(28, 91, 14, 8, red); p.oval(75, 87, 14, 8, red)
            p.oval(50, 46, 60, 60, sky)
            p.poly([(30, 30), (44, 24), (50, 34), (40, 46), (30, 42)], mint); p.poly([(60, 52), (74, 48), (70, 62), (60, 66)], mint)
            p.face(52, 46)
            p.poly([(74, 22), (74, 6), (90, 11), (74, 16)], red)
        case .oneInAKrillion:
            for y in [74, 84, 93] as [CGFloat] { p.curve((10, y), (30, y - 8), (50, y), line: 2); p.curve((50, y), (70, y + 8), (90, y), line: 2) }
            p.star(50, 44, 36, yellow)
            p.face(50, 44)
            p.sparkle(16, 22, 8); p.sparkle(84, 20, 8); p.oval(18, 56, 8, 8, white); p.oval(84, 58, 6, 6, white)
        case .deepDiver:
            p.box(24, 70, 52, 18, peach, r: 8)
            p.oval(50, 46, 60, 58, yellow)
            p.oval(50, 46, 40, 38, sky)
            p.face(50, 45)
            for x in [30, 50, 70] as [CGFloat] { p.dot(x, 80) }
            for (x, y, r) in [(84, 24, 9), (90, 10, 6), (14, 18, 7)] as [(CGFloat, CGFloat, CGFloat)] { p.oval(x, y, r, r, white) }
        case .cleanSweep:
            p.poly([(10, 88), (30, 44), (36, 50), (44, 44), (52, 50), (58, 44), (80, 88)], purple)
            p.poly([(30, 44), (34, 60), (40, 52), (46, 64), (52, 52), (58, 44), (52, 50), (44, 44), (36, 50)], red)
            p.face(44, 74)
            p.curve((44, 36), (38, 24), (46, 12)); p.curve((54, 36), (62, 26), (56, 16))
            p.poly([(92, 12), (74, 60)], nil, close: false)
            p.poly([(66, 56), (80, 62), (80, 90), (58, 82)], yellow)
            p.poly([(66, 64), (64, 82)], nil, close: false); p.poly([(74, 66), (72, 86)], nil, close: false)
        case .comebackKid:
            var b = Path()
            b.move(to: CGPoint(x: 18, y: 26))
            b.addQuadCurve(to: CGPoint(x: 78, y: 82), control: CGPoint(x: 92, y: 10))
            b.addQuadCurve(to: CGPoint(x: 60, y: 80), control: CGPoint(x: 68, y: 92))
            b.addQuadCurve(to: CGPoint(x: 22, y: 42), control: CGPoint(x: 62, y: 40))
            b.addQuadCurve(to: CGPoint(x: 18, y: 26), control: CGPoint(x: 10, y: 34))
            p.shape(b, peach)
            p.face(62, 42)
            p.curve((14, 60), (12, 88), (42, 88)); p.poly([(34, 80), (44, 88), (34, 95)], nil, close: false)
            p.sparkle(86, 18, 8)
        case .socialButterfly:
            p.bubble(22, 18, 28, white); p.bubble(80, 16, 24, mint)
            p.oval(30, 46, 38, 34, red); p.oval(70, 46, 38, 34, red)
            p.oval(34, 72, 28, 26, yellow); p.oval(66, 72, 28, 26, yellow)
            p.oval(30, 46, 14, 14, white); p.oval(70, 46, 14, 14, white)
            p.oval(50, 58, 18, 50, purple)
            p.curve((47, 34), (44, 24), (38, 24)); p.curve((53, 34), (56, 24), (62, 24))
            p.face(50, 46, gap: 4)
        case .neverGaveUp:
            p.poly([(6, 90), (54, 22), (94, 90)], mint)
            p.poly([(42, 39), (54, 22), (64, 39), (56, 44), (50, 38)], white)
            p.poly([(54, 22), (54, 4)], nil, close: false); p.poly([(54, 4), (72, 9), (54, 15)], red)
            p.curve((22, 78), (40, 84), (30, 58), line: 1.8)
            p.oval(34, 48, 18, 18, yellow); p.face(34, 47, gap: 4)
            p.poly([(40, 55), (46, 50)], nil, close: false)
            p.face(58, 70)
        case .nightOwl:
            p.oval(78, 20, 24, 24, yellow); p.sparkle(16, 20, 7); p.sparkle(34, 10, 5)
            p.poly([(28, 34), (28, 18), (44, 28)], brown); p.poly([(72, 34), (72, 18), (56, 28)], brown)
            p.oval(50, 56, 54, 62, brown)
            p.oval(50, 68, 34, 34, peach)
            p.oval(40, 44, 22, 22, white); p.oval(60, 44, 22, 22, white)
            p.dot(41, 45, 5); p.dot(59, 45, 5)
            p.poly([(46, 52), (54, 52), (50, 60)], yellow)
            p.poly([(12, 88), (88, 88)], nil, close: false)
        case .earlyBird:
            for i in 0..<7 {
                let a = CGFloat.pi + CGFloat(i) * .pi / 6
                p.poly([(50 + cos(a) * 42, 78 + sin(a) * 42), (50 + cos(a) * 50, 78 + sin(a) * 50)], nil, close: false)
            }
            var sun = Path()
            sun.addArc(center: CGPoint(x: 50, y: 78), radius: 34, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            sun.closeSubpath()
            p.shape(sun, yellow)
            p.box(6, 78, 88, 14, mint)
            p.oval(48, 62, 40, 36, sky); p.oval(42, 66, 18, 14, white)
            p.face(54, 54, gap: 5)
            p.poly([(67, 56), (80, 61), (66, 65)], peach)
            p.poly([(44, 80), (44, 87)], nil, close: false); p.poly([(54, 80), (54, 87)], nil, close: false)
        case .photoFinish:
            p.box(16, 34, 60, 46, purple, r: 9); p.box(34, 24, 22, 12, purple, r: 4)
            p.oval(46, 57, 36, 36, white); p.oval(46, 57, 25, 25, sky); p.face(46, 55, gap: 5)
            p.star(25, 22, 11, yellow)
            p.poly([(84, 92), (84, 20)], nil, close: false)
            for r in 0..<3 { for c in 0..<3 {
                p.ctx.fill(Path(CGRect(x: 66 + CGFloat(c) * 6, y: 20 + CGFloat(r) * 6, width: 6, height: 6)), with: .color((r + c) % 2 == 0 ? Palette.ink : white))
            } }
            p.shape(Path(CGRect(x: 66, y: 20, width: 18, height: 18)), nil)
        case .copycat:
            for (x, y, c) in [(34, 40, peach), (66, 64, red)] as [(CGFloat, CGFloat, Color)] {
                p.poly([(x - 22, y - 4), (x - 20, y - 26), (x - 5, y - 16)], c); p.poly([(x + 22, y - 4), (x + 20, y - 26), (x + 5, y - 16)], c)
                p.oval(x, y, 46, 40, c)
                p.face(x, y - 2)
                for s in [-1, 1] as [CGFloat] { p.poly([(x + s * 16, y + 8), (x + s * 27, y + 5)], nil, close: false); p.poly([(x + s * 16, y + 12), (x + s * 27, y + 13)], nil, close: false) }
            }
        }
    }

    var paper: Color {
        let tints = [Palette.sky, Palette.lavender, Palette.peach, Palette.mint, Palette.butter, Palette.blush]
        return tints[(Stamp.allCases.firstIndex(of: stamp) ?? 0) * 5 % tints.count].opacity(0.35)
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
                VStack(spacing: 2 * k) {
                    StampDoodle(stamp: stamp)
                        .padding(5 * k)
                        .background(RoundedRectangle(cornerRadius: 4 * k).fill(StampDoodle(stamp: stamp).paper))
                        .overlay(RoundedRectangle(cornerRadius: 4 * k).stroke(Palette.ink.opacity(0.35), lineWidth: 1))
                    Text(stamp.title).font(rounded(12 * k, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(earned, format: .dateTime.month(.abbreviated).day().year())
                        .font(rounded(8.5 * k, .medium)).foregroundStyle(Palette.softInk)
                }
                .padding(10 * k)
            } else {
                PerforatedRect().stroke(Palette.ink.opacity(0.28), style: StrokeStyle(lineWidth: 1.3 * k, dash: [4 * k, 3 * k]))
                VStack(spacing: 4 * k) {
                    Text("?").font(rounded(46 * k, .heavy)).opacity(0.3)
                    Text(stamp.title).font(rounded(12 * k, .heavy)).lineLimit(1).minimumScaleFactor(0.6).opacity(0.55)
                    Text(stamp.hint).font(rounded(9.5 * k, .medium)).opacity(0.6)
                        .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.8)
                }
                .padding(10 * k)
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

/// One page of the album: cream paper with ruled specks, a doodled border and a page number.
struct StampPage: View {
    static let perPage = 8
    static var pages: Int { (Stamp.allCases.count + perPage - 1) / perPage }

    let page: Int
    let earned: [Stamp: Date]
    var width: CGFloat = 350

    var body: some View {
        let stamps = Array(Stamp.allCases.dropFirst(page * Self.perPage).prefix(Self.perPage))
        let stampWidth = min(118, (width - 76) / 2)
        VStack(spacing: 10) {
            LazyVGrid(columns: [GridItem(.fixed(stampWidth), spacing: 18), GridItem(.fixed(stampWidth), spacing: 18)], spacing: 14) {
                ForEach(stamps) { StampView(stamp: $0, earned: earned[$0], width: stampWidth) }
            }
            Text("~ \(page + 1) ~").font(rounded(13, .bold)).foregroundStyle(Palette.softInk)
        }
        .padding(.vertical, 22)
        .frame(width: width)
        .background(paper)
    }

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
            Text("New stamp: \(stamp.title)!").font(rounded(17, .heavy)).foregroundStyle(Palette.ink)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(DoodleCard(fill: Palette.butter, seed: 5, corner: 18))
                .opacity(landed ? 1 : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("New stamp: \(stamp.title)")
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
