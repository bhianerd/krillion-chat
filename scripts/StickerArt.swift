import SwiftUI

/// The sticker pack: our own mascots, drawn in a 200 × 200 box. Rendered to PNGs on the Mac.
enum Sticker: String, CaseIterable, Identifiable {
    case cooked, lockedIn, crashedOut, mogged, noCap, glazing, cortisol, bedRotting, unc, whimsy
    var id: String { rawValue }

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
        }
    }
}

private extension View {
    /// The white die-cut edge of a sticker.
    func dieCut(_ w: CGFloat = 3) -> some View {
        shadow(color: .white, radius: 0, x: w).shadow(color: .white, radius: 0, x: -w)
            .shadow(color: .white, radius: 0, y: w).shadow(color: .white, radius: 0, y: -w)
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
                .font(.system(size: 25, weight: .black, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(Palette.ink)
                .frame(width: 184).position(x: 100, y: 177)
        }
        .frame(width: 200, height: 200)
        .compositingGroup()
        .dieCut()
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
            }
        }
    }
}

struct StickerSheet: View {
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 16), count: 5), spacing: 16) {
            ForEach(Sticker.allCases) { StickerView(sticker: $0) }
        }
        .padding(24)
        .frame(width: 1112, height: 464)
        .background(Palette.lilac)
    }
}
