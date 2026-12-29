import SwiftUI

/// The sticker pack: our own mascots, drawn in a 200 × 200 box. Rendered to PNGs on the Mac.
typealias Sticker = Stamp

extension Stamp {
    var caption: String {
        switch self {
        case .cooked: return "I'm cooked"
        case .lockedIn: return "locked in"
        case .crashedOut: return "crashed out"
        case .mogged: return "mogged"
        case .noCap: return "no cap"
        case .glazing: return "stop glazing"
        case .cortisol: return "cortisol spike"
        case .bedRotting: return "bed rotting"
        case .unc: return "unc behavior"
        case .whimsy: return "whimsy mode"
        case .avocado: return "avocado toast"
        case .adulting: return "adulting is hard"
        case .yolo: return "YOLO"
        case .onFleek: return "on fleek"
        case .cantEven: return "I can't even"
        case .squadGoals: return "squad goals"
        case .rawr: return "rawr XD"
        case .pumpkin: return "pumpkin spice\neverything"
        case .ermahgerd: return "ermahgerd"
        case .keepCalm: return ""   // it's on the poster
        default: return title   // 1.6 stickers are drawn in scripts/stickers-1.6.html
        }
    }
}

private extension View {
    /// A sticker's die-cut edge.
    func dieCut(_ w: CGFloat = 3, _ color: Color = .white) -> some View {
        shadow(color: color, radius: 0, x: w).shadow(color: color, radius: 0, x: -w)
            .shadow(color: color, radius: 0, y: w).shadow(color: color, radius: 0, y: -w)
    }
}

struct StickerView: View {
    let sticker: Sticker

    private let red = Color(red: 1.0, green: 0.42, blue: 0.45)
    private let pan = Color(red: 0.42, green: 0.38, blue: 0.50)

    var body: some View {
        ZStack {
            art.frame(width: 200, height: 160).frame(width: 200, height: 200, alignment: .top)
            Text(sticker.caption)
                .font(.system(size: sticker == .pumpkin ? 18 : 25, weight: .black, design: .rounded)).lineLimit(sticker == .pumpkin ? 2 : 1).lineSpacing(-3).multilineTextAlignment(.center).minimumScaleFactor(0.6)
                .foregroundStyle(Palette.ink)
                .frame(width: 184).position(x: 100, y: 177)
        }
        .frame(width: 200, height: 200)
        .scaleEffect(0.91)
        .compositingGroup()
        .dieCut()
        .compositingGroup()
        .dieCut(2.5, sticker.edition.border)
        .overlay(alignment: .topLeading) {
            Text(sticker.edition.tag).font(.system(size: 11, weight: .black, design: .rounded)).foregroundStyle(.white)
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(Capsule().fill(sticker.edition.tagColor))
                .overlay(Capsule().stroke(.white, lineWidth: 1.5))
                .padding(.leading, 5).padding(.top, 5)
        }
        .shadow(color: Palette.ink.opacity(0.3), radius: 1.5, y: 1.5)
    }

    private func pen(_ draw: @escaping (Pen) -> Void) -> some View {
        Canvas { ctx, _ in draw(Pen(ctx: ctx)) }.frame(width: 200, height: 160)
    }
    private func mascot(_ g: Game, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ mood: MascotMood = .happy, turn: Double = 0) -> some View {
        Mascot(game: g, size: size).rotationEffect(.degrees(turn)).position(x: x, y: y).environment(\.mascotMood, mood)
    }
    private func drop(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 1) {
        var d = Path()
        d.move(to: CGPoint(x: x, y: y - 9 * s))
        d.addCurve(to: CGPoint(x: x, y: y + 6 * s), control1: CGPoint(x: x + 9 * s, y: y + 1 * s), control2: CGPoint(x: x + 5 * s, y: y + 6 * s))
        d.addCurve(to: CGPoint(x: x, y: y - 9 * s), control1: CGPoint(x: x - 5 * s, y: y + 6 * s), control2: CGPoint(x: x - 9 * s, y: y + 1 * s))
        p.shape(d, Palette.sky, line: 2)
    }
    private func flame(_ p: Pen, _ x: CGFloat, _ base: CGFloat, _ h: CGFloat) {
        for (k, c) in [(1.0, red), (0.55, Palette.butter)] as [(CGFloat, Color)] {
            var f = Path()
            f.move(to: CGPoint(x: x, y: base - h * k))
            f.addCurve(to: CGPoint(x: x, y: base), control1: CGPoint(x: x + h * 0.6 * k, y: base - h * 0.35 * k), control2: CGPoint(x: x + h * 0.4 * k, y: base))
            f.addCurve(to: CGPoint(x: x, y: base - h * k), control1: CGPoint(x: x - h * 0.4 * k, y: base), control2: CGPoint(x: x - h * 0.6 * k, y: base - h * 0.35 * k))
            p.shape(f, c, line: 2)
        }
    }

    private func shades(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ gap: CGFloat) {
        for s in [-1, 1] as [CGFloat] { p.box(x + s * gap - gap * 0.85, y - gap * 0.6, gap * 1.7, gap * 1.3, Palette.ink, r: gap * 0.5) }
        p.poly([(x - gap, y - gap * 0.3), (x + gap, y - gap * 0.3)], nil, close: false)
    }

    @ViewBuilder private var art: some View {
        ZStack {
            switch sticker {
            case .cooked:
                pen { p in
                    for x in [52, 78, 104, 130] as [CGFloat] { flame(p, x, 158, 26) }
                    p.poly([(150, 108), (194, 92), (196, 101), (156, 120)], Palette.peach)
                    p.oval(92, 112, 140, 44, pan)
                    for x in [26, 160] as [CGFloat] { p.curve((x, 70), (x + 10, 58), (x, 46)); p.curve((x, 46), (x - 10, 34), (x, 22)) }
                }
                mascot(.krillion, 92, 72, 104, .worried, turn: -6)
                pen { p in
                    var rim = Path()
                    rim.move(to: CGPoint(x: 22, y: 112))
                    rim.addQuadCurve(to: CGPoint(x: 162, y: 112), control: CGPoint(x: 92, y: 134))
                    rim.addQuadCurve(to: CGPoint(x: 140, y: 140), control: CGPoint(x: 160, y: 132))
                    rim.addQuadCurve(to: CGPoint(x: 44, y: 140), control: CGPoint(x: 92, y: 150))
                    rim.addQuadCurve(to: CGPoint(x: 22, y: 112), control: CGPoint(x: 24, y: 132))
                    p.shape(rim, pan)
                    drop(p, 146, 52); drop(p, 56, 40, 0.8); drop(p, 140, 84, 0.7)
                }
            case .lockedIn:
                pen { p in
                    for i in 0..<14 where !(3...5).contains(i) {
                        let a = CGFloat(i) / 14 * 2 * .pi + 0.2
                        p.poly([(100 + cos(a) * 70, 82 + sin(a) * 66), (100 + cos(a) * 92, 82 + sin(a) * 78)], nil, close: false)
                    }
                }
                mascot(.maptap, 100, 84, 112, .focused)
                pen { p in
                    var band = Path()
                    band.addArc(center: CGPoint(x: 100, y: 82), radius: 53, startAngle: .degrees(190), endAngle: .degrees(350), clockwise: false)
                    p.ctx.stroke(band, with: .color(Palette.ink), style: StrokeStyle(lineWidth: 11, lineCap: .round))
                    p.ctx.stroke(band, with: .color(Palette.lavender), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    p.box(38, 66, 20, 36, Palette.blush, r: 9); p.box(142, 66, 20, 36, Palette.blush, r: 9)
                }
            case .crashedOut:
                pen { p in
                    for (x, top) in [(78, 14), (100, 4), (122, 14)] as [(CGFloat, CGFloat)] {
                        var jet = Path()
                        jet.move(to: CGPoint(x: 100 - 12, y: 66)); jet.addQuadCurve(to: CGPoint(x: x, y: top), control: CGPoint(x: x - 6, y: 34))
                        jet.addQuadCurve(to: CGPoint(x: 112, y: 66), control: CGPoint(x: x + 12, y: 34)); jet.closeSubpath()
                        p.shape(jet, x == 100 ? Palette.butter : red)
                    }
                    for (x, y, r) in [(46, 26, 14), (154, 28, 16), (30, 58, 9), (172, 62, 10), (64, 8, 8), (140, 6, 8)] as [(CGFloat, CGFloat, CGFloat)] { p.oval(x, y, r, r, red) }
                    p.curve((62, 112), (28, 110), (22, 78), line: 5); p.curve((138, 112), (172, 112), (180, 84), line: 5)
                    for (x, s) in [(12, -1), (190, 1)] as [(CGFloat, CGFloat)] { p.curve((x, 72), (x + 6 * s, 82), (x, 92)) }
                }
                mascot(.kabloom, 100, 100, 112, .dizzy, turn: 5)
            case .mogged:
                mascot(.krillion, 78, 84, 136, .smug)
                pen { p in
                    p.poly([(72, 50), (66, 22), (82, 34), (95, 14), (106, 34), (122, 24), (116, 52)], Palette.butter)
                    for (x, y) in [(66, 21), (95, 13), (122, 23)] as [(CGFloat, CGFloat)] { p.oval(x, y, 9, 9, Palette.blush) }
                    p.sparkle(150, 40, 10); p.sparkle(26, 34, 8)
                    drop(p, 188, 108, 0.6)
                    p.oval(168, 152, 44, 7, Palette.ink.opacity(0.15))
                }
                mascot(.maptap, 168, 130, 42, .worried)
            case .noCap:
                mascot(.krillion, 66, 94, 112)
                pen { p in
                    p.poly([(106, 112), (126, 106)], nil, close: false)
                    p.box(124, 92, 72, 38, .white, r: 8)
                    var cap = Path()
                    cap.move(to: CGPoint(x: 130, y: 50)); cap.addQuadCurve(to: CGPoint(x: 178, y: 34), control: CGPoint(x: 138, y: 8)); cap.closeSubpath()
                    p.shape(cap, Palette.lavender)
                    p.poly([(130, 50), (112, 60), (116, 66), (142, 52)], Palette.lavender)
                    p.oval(150, 20, 7, 7, Palette.butter)
                    p.curve((92, 46), (96, 24), (116, 18)); p.curve((104, 52), (110, 38), (122, 32))
                    p.curve((186, 46), (190, 56), (184, 64))
                }
                Text("3,150 m").font(.system(size: 17, weight: .black, design: .rounded)).foregroundStyle(Palette.ink).position(x: 160, y: 111)
            case .glazing:
                mascot(.maptap, 100, 88, 124, .worried)
                pen { p in
                    var g = Path()
                    g.move(to: CGPoint(x: 50, y: 78))
                    g.addCurve(to: CGPoint(x: 150, y: 78), control1: CGPoint(x: 56, y: 12), control2: CGPoint(x: 144, y: 12))
                    g.addQuadCurve(to: CGPoint(x: 138, y: 112), control: CGPoint(x: 156, y: 116))
                    g.addQuadCurve(to: CGPoint(x: 126, y: 70), control: CGPoint(x: 134, y: 78))
                    g.addQuadCurve(to: CGPoint(x: 112, y: 64), control: CGPoint(x: 118, y: 62))
                    g.addQuadCurve(to: CGPoint(x: 100, y: 76), control: CGPoint(x: 106, y: 82))
                    g.addQuadCurve(to: CGPoint(x: 90, y: 64), control: CGPoint(x: 96, y: 62))
                    g.addQuadCurve(to: CGPoint(x: 74, y: 72), control: CGPoint(x: 80, y: 62))
                    g.addQuadCurve(to: CGPoint(x: 62, y: 122), control: CGPoint(x: 70, y: 118))
                    g.addQuadCurve(to: CGPoint(x: 50, y: 78), control: CGPoint(x: 46, y: 118))
                    p.shape(g, Palette.blush)
                    let colors = [Palette.butter, Palette.mint, Palette.sky, Palette.lavender, .white]
                    for (i, s) in ([(72, 50, 0.5), (88, 38, -0.4), (104, 50, 0.9), (118, 36, 0.2), (130, 52, -0.7), (62, 70, 0.1), (140, 74, 0.6), (96, 58, -0.9)] as [(CGFloat, CGFloat, CGFloat)]).enumerated() {
                        var line = Path()
                        line.move(to: CGPoint(x: s.0 - cos(s.2) * 4, y: s.1 - sin(s.2) * 4)); line.addLine(to: CGPoint(x: s.0 + cos(s.2) * 4, y: s.1 + sin(s.2) * 4))
                        p.ctx.stroke(line, with: .color(colors[i % colors.count]), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    }
                    p.sparkle(36, 40, 9); p.sparkle(166, 42, 10)
                }
            case .cortisol:
                pen { p in
                    p.box(88, 12, 108, 96, .white, r: 10)
                    p.poly([(100, 24), (100, 96), (186, 96)], nil, close: false)
                    var l = Path()
                    l.addLines([(104, 84), (116, 78), (124, 88), (136, 70), (146, 80), (168, 26)].map { CGPoint(x: $0.0, y: $0.1) })
                    p.ctx.stroke(l, with: .color(red), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    p.poly([(158, 30), (172, 18), (176, 36)], red)
                }
                mascot(.kabloom, 62, 100, 112, .worried, turn: -4)
                pen { p in drop(p, 22, 66, 0.9); drop(p, 108, 120, 0.8) }
            case .bedRotting:
                pen { p in
                    p.box(8, 48, 12, 104, Palette.peach); p.box(180, 92, 12, 60, Palette.peach)
                    p.box(18, 116, 164, 26, .white, r: 8)
                    p.box(20, 76, 62, 44, .white, r: 16)
                }
                mascot(.krillion, 76, 80, 98, .sleepy, turn: -8)
                pen { p in
                    p.ctx.fill(Path(ellipseIn: CGRect(x: 104, y: 26, width: 78, height: 66)), with: .color(Palette.sky.opacity(0.35)))
                    p.box(130, 40, 26, 42, pan, r: 5); p.box(134, 45, 18, 30, Palette.sky, r: 2)
                    var b = Path()
                    b.move(to: CGPoint(x: 34, y: 104))
                    b.addQuadCurve(to: CGPoint(x: 122, y: 98), control: CGPoint(x: 80, y: 88))
                    b.addQuadCurve(to: CGPoint(x: 182, y: 110), control: CGPoint(x: 160, y: 94))
                    b.addLine(to: CGPoint(x: 182, y: 146)); b.addLine(to: CGPoint(x: 34, y: 146)); b.closeSubpath()
                    p.shape(b, Palette.lavender)
                    for (x, y) in [(62, 124), (98, 116), (134, 126), (164, 120)] as [(CGFloat, CGFloat)] { p.star(x, y, 7, Palette.butter) }
                    p.curve((122, 100), (126, 88), (134, 80), line: 4)
                }
            case .unc:
                mascot(.kabloom, 92, 88, 128)
                pen { p in
                    let lens = Path { l in
                        l.addEllipse(in: CGRect(x: 65, y: 94, width: 27, height: 27)); l.addEllipse(in: CGRect(x: 92.5, y: 94, width: 27, height: 27))
                        l.move(to: CGPoint(x: 65, y: 106)); l.addLine(to: CGPoint(x: 52, y: 102)); l.move(to: CGPoint(x: 119, y: 106)); l.addLine(to: CGPoint(x: 132, y: 102))
                    }
                    p.ctx.stroke(lens, with: .color(Palette.ink), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
                    var m = Path()
                    m.move(to: CGPoint(x: 92, y: 120))
                    m.addQuadCurve(to: CGPoint(x: 66, y: 134), control: CGPoint(x: 74, y: 118)); m.addQuadCurve(to: CGPoint(x: 92, y: 130), control: CGPoint(x: 82, y: 138))
                    m.addQuadCurve(to: CGPoint(x: 118, y: 134), control: CGPoint(x: 102, y: 138)); m.addQuadCurve(to: CGPoint(x: 92, y: 120), control: CGPoint(x: 110, y: 118))
                    p.shape(m, .white)
                    var c = Path()
                    c.move(to: CGPoint(x: 166, y: 152)); c.addLine(to: CGPoint(x: 166, y: 84)); c.addQuadCurve(to: CGPoint(x: 190, y: 84), control: CGPoint(x: 178, y: 56))
                    p.ctx.stroke(c, with: .color(Palette.ink), style: StrokeStyle(lineWidth: 11, lineCap: .round))
                    p.ctx.stroke(c, with: .color(Color(red: 0.75, green: 0.55, blue: 0.42)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    p.curve((136, 118), (152, 120), (164, 106), line: 5)
                }
            case .whimsy:
                pen { p in
                    var s = Path()
                    s.move(to: CGPoint(x: 14, y: 120))
                    s.addCurve(to: CGPoint(x: 186, y: 110), control1: CGPoint(x: 50, y: 180), control2: CGPoint(x: 150, y: 170))
                    s.addCurve(to: CGPoint(x: 30, y: 46), control1: CGPoint(x: 214, y: 50), control2: CGPoint(x: 60, y: 110))
                    s.addCurve(to: CGPoint(x: 164, y: 26), control1: CGPoint(x: 20, y: 0), control2: CGPoint(x: 120, y: -6))
                    for (w, c) in [(13, Palette.lavender), (8, Palette.mint), (3, Palette.butter)] as [(CGFloat, Color)] {
                        p.ctx.stroke(s, with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round))
                    }
                }
                mascot(.maptap, 100, 44, 74, turn: 12)
                mascot(.krillion, 50, 104, 84, turn: -16)
                mascot(.kabloom, 150, 106, 78, turn: 14)
                pen { p in
                    for (x, y, r) in [(22, 30, 11), (178, 32, 12), (100, 98, 10), (14, 84, 7), (188, 72, 8), (100, 146, 9), (66, 14, 6), (136, 12, 6)] as [(CGFloat, CGFloat, CGFloat)] { p.sparkle(x, y, r) }
                }
            case .avocado:
                mascot(.maptap, 76, 90, 116)
                pen { p in
                    p.curve((118, 112), (126, 116), (134, 108), line: 5)
                    p.box(124, 44, 66, 68, Color(red: 0.82, green: 0.60, blue: 0.40), r: 18)
                    p.box(131, 51, 52, 54, Color(red: 0.97, green: 0.87, blue: 0.68), r: 14)
                    p.oval(157, 78, 42, 46, Color(red: 0.66, green: 0.84, blue: 0.48))
                    p.oval(157, 84, 19, 19, Color(red: 0.55, green: 0.38, blue: 0.26))
                    p.sparkle(118, 28, 10); p.sparkle(184, 26, 9); p.sparkle(20, 40, 8)
                }
            case .adulting:
                mascot(.krillion, 96, 66, 112, .worried)
                pen { p in
                    p.poly([(104, 96), (116, 96), (113, 104), (119, 124), (110, 134), (101, 124), (107, 104)], red)
                    let sheets: [(CGFloat, CGFloat, CGFloat)] = [(14, 118, -8), (58, 126, 6), (104, 124, -5), (142, 116, 9), (32, 136, 3), (80, 140, -4), (126, 138, 5)]
                    for (x, y, tilt) in sheets {
                        p.poly([(x, y + tilt), (x + 46, y), (x + 50, y + 30), (x + 4, y + 30 + tilt * 0.4)].map { ($0.0, min($0.1, 157)) }, .white)
                        p.curve((x + 10, y + 10 + tilt * 0.7), (x + 22, y + 9 + tilt * 0.4), (x + 36, y + 8), line: 2)
                    }
                    for (x, y) in [(30, 138), (164, 138), (74, 148), (118, 150)] as [(CGFloat, CGFloat)] { p.oval(x, y, 9, 9, red) }
                    drop(p, 150, 42); drop(p, 60, 34, 0.8)
                }
            case .yolo:
                pen { p in
                    p.poly([(2, 158), (2, 100), (50, 100), (58, 112), (48, 124), (56, 140), (46, 158)], Palette.peach)
                    p.box(0, 92, 56, 14, Palette.mint, r: 6)
                    for (dx, dy) in [(0, 0), (26, -8)] as [(CGFloat, CGFloat)] {
                        var w = Path()
                        w.move(to: CGPoint(x: 112 + dx, y: 76 + dy))
                        w.addQuadCurve(to: CGPoint(x: 64 + dx, y: 12 + dy + 6), control: CGPoint(x: 66 + dx, y: 56 + dy))
                        w.addQuadCurve(to: CGPoint(x: 86 + dx, y: 28 + dy), control: CGPoint(x: 80 + dx, y: 16 + dy))
                        w.addQuadCurve(to: CGPoint(x: 102 + dx, y: 42 + dy), control: CGPoint(x: 100 + dx, y: 28 + dy))
                        w.addQuadCurve(to: CGPoint(x: 120 + dx, y: 64 + dy), control: CGPoint(x: 116 + dx, y: 44 + dy))
                        w.closeSubpath()
                        p.shape(w, .white)
                    }
                }
                mascot(.krillion, 128, 88, 108, turn: -14)
                pen { p in
                    p.curve((64, 124), (76, 128), (86, 140)); p.curve((70, 146), (80, 148), (88, 156))
                    p.sparkle(30, 50, 10); p.sparkle(24, 76, 6); p.sparkle(182, 140, 9)
                }
            case .onFleek:
                mascot(.kabloom, 100, 86, 136, .smug)
                pen { p in
                    for side in [-1, 1] as [CGFloat] {
                        var b = Path()
                        b.move(to: CGPoint(x: 100 + side * 4, y: 97))
                        b.addQuadCurve(to: CGPoint(x: 100 + side * 28, y: 93), control: CGPoint(x: 100 + side * 18, y: 80))
                        b.addQuadCurve(to: CGPoint(x: 100 + side * 5, y: 102), control: CGPoint(x: 100 + side * 17, y: 90))
                        b.closeSubpath()
                        p.ctx.fill(b, with: .color(Palette.ink))
                    }
                    p.sparkle(34, 60, 12); p.sparkle(166, 60, 12); p.sparkle(176, 104, 8); p.sparkle(22, 100, 8)
                }
            case .cantEven:
                pen { p in
                    p.box(26, 138, 12, 18, Palette.ink, r: 3); p.box(162, 138, 12, 18, Palette.ink, r: 3)
                    p.box(18, 44, 164, 84, Palette.lavender, r: 24)
                }
                mascot(.kabloom, 102, 82, 106, .dizzy, turn: -68)
                pen { p in
                    p.box(20, 112, 160, 34, Palette.lavender, r: 10)
                    p.box(4, 84, 32, 62, Palette.lilac, r: 14); p.box(164, 84, 32, 62, Palette.lilac, r: 14)
                    p.curve((90, 30), (82, 22), (88, 14)); p.curve((106, 28), (98, 20), (104, 12)); p.curve((122, 30), (114, 22), (120, 14))
                    drop(p, 60, 30, 0.8)
                }
            case .squadGoals:
                pen { p in
                    p.curve((132, 46), (148, 40), (152, 20), line: 5); p.curve((68, 46), (52, 40), (48, 20), line: 5)
                }
                mascot(.maptap, 100, 56, 88)
                mascot(.krillion, 50, 106, 96, turn: -6)
                mascot(.kabloom, 150, 104, 94, turn: 5)
                pen { p in
                    shades(p, 107, 63, 10); shades(p, 63, 102, 8.5); shades(p, 149, 119, 9.5)
                    p.star(22, 34, 10, Palette.butter); p.star(178, 34, 10, Palette.butter); p.star(100, 148, 9, Palette.butter)
                    p.sparkle(30, 62, 7); p.sparkle(180, 64, 7)
                }
            case .rawr:
                mascot(.krillion, 88, 88, 132)
                pen { p in
                    let hair = Color(red: 0.26, green: 0.22, blue: 0.36)
                    var h = Path()
                    h.move(to: CGPoint(x: 72, y: 104))
                    h.addQuadCurve(to: CGPoint(x: 106, y: 54), control: CGPoint(x: 64, y: 58))
                    h.addQuadCurve(to: CGPoint(x: 140, y: 84), control: CGPoint(x: 142, y: 54))
                    h.addQuadCurve(to: CGPoint(x: 122, y: 70), control: CGPoint(x: 132, y: 74))
                    h.addQuadCurve(to: CGPoint(x: 88, y: 114), control: CGPoint(x: 112, y: 100))
                    h.addQuadCurve(to: CGPoint(x: 72, y: 104), control: CGPoint(x: 80, y: 114))
                    p.shape(h, hair)
                    var streak = Path()
                    streak.move(to: CGPoint(x: 108, y: 60)); streak.addQuadCurve(to: CGPoint(x: 84, y: 106), control: CGPoint(x: 104, y: 92))
                    p.ctx.stroke(streak, with: .color(Palette.blush), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    p.curve((136, 112), (150, 112), (156, 98), line: 5)
                    for dx in [-6, 0, 6] as [CGFloat] { p.poly([(156 + dx * 0.6, 98), (156 + dx * 1.4, 88)], nil, close: false) }
                    for (x, y) in [(40, 40), (172, 56)] as [(CGFloat, CGFloat)] {
                        var heart = Path()
                        heart.move(to: CGPoint(x: x, y: y + 12))
                        heart.addCurve(to: CGPoint(x: x, y: y - 4), control1: CGPoint(x: x - 18, y: y), control2: CGPoint(x: x - 8, y: y - 14))
                        heart.addCurve(to: CGPoint(x: x, y: y + 12), control1: CGPoint(x: x + 8, y: y - 14), control2: CGPoint(x: x + 18, y: y))
                        p.shape(heart, red)
                    }
                }
            case .pumpkin:
                mascot(.kabloom, 92, 98, 116)
                pen { p in
                    let foam = Color(red: 1.0, green: 0.95, blue: 0.87), spice = Color(red: 0.98, green: 0.62, blue: 0.30)
                    for (x, y, w, h) in [(92, 30, 34, 26), (74, 46, 38, 30), (112, 46, 38, 30), (92, 58, 58, 32)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { p.oval(x, y, w, h, foam) }
                    var d = Path()
                    d.move(to: CGPoint(x: 68, y: 66)); d.addQuadCurve(to: CGPoint(x: 116, y: 66), control: CGPoint(x: 92, y: 56))
                    d.addQuadCurve(to: CGPoint(x: 112, y: 96), control: CGPoint(x: 124, y: 96)); d.addQuadCurve(to: CGPoint(x: 100, y: 78), control: CGPoint(x: 106, y: 80))
                    d.addQuadCurve(to: CGPoint(x: 86, y: 90), control: CGPoint(x: 92, y: 98)); d.addQuadCurve(to: CGPoint(x: 78, y: 80), control: CGPoint(x: 82, y: 78))
                    d.addQuadCurve(to: CGPoint(x: 68, y: 66), control: CGPoint(x: 64, y: 88))
                    p.shape(d, foam)
                    for (x, y) in [(84, 30), (98, 36), (74, 44), (114, 44), (92, 54)] as [(CGFloat, CGFloat)] { p.ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 4, height: 4)), with: .color(spice)) }
                    for (x, y, r) in [(48, 30, 11), (138, 26, 13), (40, 58, 8), (148, 56, 9)] as [(CGFloat, CGFloat, CGFloat)] { p.oval(x, y, r, r, foam) }
                    p.poly([(168, 118), (166, 104), (175, 102), (174, 118)], Palette.mint)
                    p.oval(156, 136, 28, 34, spice); p.oval(186, 136, 24, 34, spice); p.oval(171, 136, 24, 38, spice)
                }
            case .ermahgerd:
                mascot(.maptap, 100, 84, 128, .starry)
                pen { p in
                    p.curve((42, 132), (48, 116), (62, 112), line: 5); p.curve((158, 132), (152, 116), (138, 112), line: 5)
                    for (x, y, r) in [(28, 42, 12), (174, 40, 13), (14, 84, 8), (188, 88, 8), (150, 12, 7), (48, 12, 7)] as [(CGFloat, CGFloat, CGFloat)] { p.sparkle(x, y, r) }
                }
            case .keepCalm:
                ZStack {
                    pen { p in
                        p.box(38, 3, 124, 154, red, r: 8)
                        p.poly([(84, 34), (80, 16), (91, 24), (100, 11), (109, 24), (120, 16), (116, 34)], Palette.butter)
                    }
                    mascot(.krillion, 95, 70, 74)
                    VStack(spacing: -1) {
                        Text("KEEP CALM").font(.system(size: 17, weight: .black, design: .rounded))
                        Text("and").font(.system(size: 10, weight: .heavy, design: .rounded))
                        Text("PLAY ON").font(.system(size: 17, weight: .black, design: .rounded))
                    }
                    .foregroundStyle(.white).position(x: 100, y: 129)
                }
                .frame(width: 200, height: 160)
                .scaleEffect(1.2, anchor: .top)
            default:
                EmptyView()   // 1.6 stickers are drawn in scripts/stickers-1.6.html
            }
        }
    }
}

struct StickerSheet: View {
    let stickers: [Sticker]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 16), count: 5), spacing: 16) {
            ForEach(stickers) { StickerView(sticker: $0) }
        }
        .padding(24)
        .frame(width: 1112, height: 464)
        .background(Palette.lilac)
    }
}
