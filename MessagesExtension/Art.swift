import SwiftUI

// Daily Doodle Club's own storybook look: soft pastels, wobbly hand-drawn shapes and three
// original mascots drawn from simple shapes. No logos, colours or art from the games themselves.
// This file is plain SwiftUI (no UIKit) so the icon generator in scripts/ can draw with it on macOS.

enum Palette {
    static let cream = Color(red: 1.00, green: 0.97, blue: 0.96)
    static let lilac = Color(red: 0.93, green: 0.91, blue: 1.00)
    static let ink = Color(red: 0.31, green: 0.22, blue: 0.38)
    static let softInk = Color(red: 0.31, green: 0.22, blue: 0.38).opacity(0.65)
    static let blush = Color(red: 1.00, green: 0.55, blue: 0.62)
    static let butter = Color(red: 1.00, green: 0.86, blue: 0.45)
    static let mint = Color(red: 0.62, green: 0.90, blue: 0.78)
    static let sky = Color(red: 0.62, green: 0.83, blue: 1.00)
    static let lavender = Color(red: 0.80, green: 0.72, blue: 1.00)
    static let peach = Color(red: 1.00, green: 0.78, blue: 0.64)
    static let confetti: [Color] = [blush, butter, mint, sky, lavender, peach]
}

// MARK: - Wobbly shapes

/// A closed blob whose edge wobbles a little, like a shape drawn by hand.
struct WobblyBlob: Shape {
    var seed: Double = 0
    var wobble: Double = 0.06
    var lobes: Int = 3
    var points: Int = 36

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let pts: [CGPoint] = (0..<points).map { i in
            let t = Double(i) / Double(points) * 2 * .pi
            let r = 1 + wobble * sin(Double(lobes) * t + seed) + wobble * 0.5 * sin(Double(lobes + 2) * t + seed * 1.7)
            return CGPoint(x: c.x + rect.width / 2 * CGFloat(r * cos(t)),
                           y: c.y + rect.height / 2 * CGFloat(r * sin(t)))
        }
        var p = Path()
        let mid = { (a: CGPoint, b: CGPoint) in CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        p.move(to: mid(pts[points - 1], pts[0]))
        for i in 0..<points {
            p.addQuadCurve(to: mid(pts[i], pts[(i + 1) % points]), control: pts[i])
        }
        p.closeSubpath()
        return p
    }
}

/// A rounded card with a slightly wobbly outline drawn twice, like a pencil sketch.
struct DoodleCard: View {
    var fill: Color
    var stroke: Color = Palette.ink.opacity(0.55)
    var seed: Double = 1
    var corner: CGFloat = 26

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous).fill(fill)
            WobblyRect(corner: corner, seed: seed).stroke(stroke, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            WobblyRect(corner: corner, seed: seed + 2.3).stroke(stroke.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
    }
}

/// A rounded rectangle traced with a gently shaky line.
struct WobblyRect: Shape {
    var corner: CGFloat
    var seed: Double

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: 1.5, dy: 1.5)
        let c = min(corner, min(r.width, r.height) / 2)
        // Corner centres, walked clockwise from the top-right.
        let centres = [CGPoint(x: r.maxX - c, y: r.minY + c), CGPoint(x: r.maxX - c, y: r.maxY - c),
                       CGPoint(x: r.minX + c, y: r.maxY - c), CGPoint(x: r.minX + c, y: r.minY + c)]
        var pts: [CGPoint] = []
        for (k, centre) in centres.enumerated() {
            let a0 = -Double.pi / 2 + Double(k) * .pi / 2
            for j in 0...6 {
                let a = a0 + Double(j) / 6 * .pi / 2
                pts.append(CGPoint(x: centre.x + c * CGFloat(cos(a)), y: centre.y + c * CGFloat(sin(a))))
            }
            // Points along the straight edge to the next corner.
            let next = centres[(k + 1) % 4]
            let a1 = a0 + .pi / 2
            let from = CGPoint(x: centre.x + c * CGFloat(cos(a1)), y: centre.y + c * CGFloat(sin(a1)))
            let to = CGPoint(x: next.x + c * CGFloat(cos(a1)), y: next.y + c * CGFloat(sin(a1)))
            for j in 1..<10 {
                let t = CGFloat(j) / 10
                pts.append(CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t))
            }
        }
        var out = Path()
        for (i, pt) in pts.enumerated() {
            let j = CGFloat(sin(Double(i) * 0.9 + seed) * 1.1 + sin(Double(i) * 0.37 + seed * 2) * 0.8)
            let p = CGPoint(x: pt.x + j, y: pt.y - j * 0.6)
            if i == 0 { out.move(to: p) } else { out.addLine(to: p) }
        }
        out.closeSubpath()
        return out
    }
}

/// Little four-point sparkle.
struct Sparkle: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: c)
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: c)
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: c)
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: c)
        return p
    }
}

/// Bubbles and sparkles scattered over a background. `phase` drifts them upward when animated.
struct FloatingBits: View {
    var phase: Double = 0
    var count = 14
    var tint: Color = .white

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<count, id: \.self) { i in
                let r = Self.rand(i)
                let x = r.0 * geo.size.width
                let travel = geo.size.height + 40
                let y = (r.1 * travel - phase * (8 + r.2 * 14)).truncatingRemainder(dividingBy: travel)
                let yy = (y < 0 ? y + travel : y) - 20
                let size = 6 + r.2 * 16
                Group {
                    if i % 3 == 0 {
                        Sparkle().fill(Palette.butter.opacity(0.9))
                    } else {
                        Circle().stroke(tint.opacity(0.75), lineWidth: 1.5)
                            .background(Circle().fill(tint.opacity(0.25)))
                    }
                }
                .frame(width: size, height: size)
                .position(x: x + CGFloat(sin(phase * 0.8 + Double(i))) * 6, y: yy)
            }
        }
        .allowsHitTesting(false)
    }

    private static func rand(_ i: Int) -> (CGFloat, CGFloat, CGFloat) {
        func f(_ n: Double) -> CGFloat { CGFloat((sin(n) * 43758.5453).truncatingRemainder(dividingBy: 1)).magnitude }
        let d = Double(i)
        return (f(d * 12.9898 + 1), f(d * 78.233 + 3), f(d * 39.425 + 7))
    }
}

// MARK: - Mascots (each drawn in a 100×100 space)

private let outline = Palette.ink.opacity(0.8)

/// What a mascot's face is doing (for stickers).
enum MascotMood { case happy, worried, focused, dizzy, smug, sleepy, starry }

private struct MascotMoodKey: EnvironmentKey { static let defaultValue = MascotMood.happy }
extension EnvironmentValues {
    var mascotMood: MascotMood {
        get { self[MascotMoodKey.self] }
        set { self[MascotMoodKey.self] = newValue }
    }
}

struct Face: View {
    @Environment(\.mascotMood) private var mood
    var eyeGap: CGFloat = 14
    var eyeSize: CGFloat = 13
    var cheek: Color = Palette.blush

    var body: some View {
        ZStack {
            ForEach([-1.0, 1.0], id: \.self) { side in
                ZStack {
                    Circle().fill(.white)
                    Circle().stroke(outline, lineWidth: 1.6)
                    if mood == .dizzy {
                        Path { p in
                            let a = eyeSize * 0.28, b = eyeSize * 0.72
                            p.move(to: CGPoint(x: a, y: a)); p.addLine(to: CGPoint(x: b, y: b))
                            p.move(to: CGPoint(x: b, y: a)); p.addLine(to: CGPoint(x: a, y: b))
                        }.stroke(Palette.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    } else if mood == .starry {
                        Circle().fill(Palette.ink).padding(1.4)
                        Sparkle().fill(Palette.butter).frame(width: eyeSize * 0.8, height: eyeSize * 0.8)
                    } else {
                        let pupil = mood == .worried ? eyeSize * 0.4 : eyeSize * 0.6
                        Circle().fill(Palette.ink).frame(width: pupil, height: pupil).offset(x: 1, y: 1.2)
                        Circle().fill(.white).frame(width: eyeSize * 0.22, height: eyeSize * 0.22).offset(x: -0.6, y: -1.4)
                    }
                    if mood == .smug || mood == .sleepy {   // heavy eyelids
                        Circle().trim(from: 0.5, to: 1).fill(cheek)
                        Circle().trim(from: 0.5, to: 1).stroke(outline, lineWidth: 1.6)
                        Rectangle().fill(outline).frame(height: 1.6)
                    }
                    if mood == .worried || mood == .focused {   // eyebrows
                        Capsule().fill(Palette.ink).frame(width: eyeSize * 0.85, height: 2.2)
                            .rotationEffect(.degrees(side * (mood == .focused ? -20 : 20)))
                            .offset(y: -eyeSize * (mood == .focused ? 0.5 : 0.75))
                    }
                }
                .frame(width: eyeSize, height: eyeSize)
                .offset(x: side * eyeGap / 2 * 1.0)
                Ellipse().fill(cheek.opacity(0.75)).frame(width: 9, height: 5.5)
                    .offset(x: side * (eyeGap / 2 + 9), y: 10)
            }
            switch mood {
            case .happy, .smug:
                Smile().stroke(Palette.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 9, height: 4.5).rotationEffect(.degrees(mood == .smug ? -16 : 0)).offset(x: mood == .smug ? 2 : 0, y: 11)
            case .worried:
                Smile().stroke(Palette.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 9, height: 4.5).rotationEffect(.degrees(180)).offset(y: 12)
            case .focused, .sleepy:
                Capsule().fill(Palette.ink).frame(width: 9, height: 2).offset(y: 12)
            case .dizzy, .starry:
                Ellipse().fill(Palette.ink).frame(width: 9, height: 11).offset(y: 14)
            }
        }
    }
}

struct Smile: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY * 1.6))
        return p
    }
}

/// A pink krill with big eyes and curly antennae.
struct KrillMascot: View {
    private let body1 = Color(red: 1.00, green: 0.60, blue: 0.70)
    private let body2 = Color(red: 1.00, green: 0.72, blue: 0.79)

    var body: some View {
        ZStack {
            // Antennae
            Path { p in
                p.move(to: CGPoint(x: 58, y: 32)); p.addQuadCurve(to: CGPoint(x: 70, y: 6), control: CGPoint(x: 52, y: 14))
                p.move(to: CGPoint(x: 66, y: 32)); p.addQuadCurve(to: CGPoint(x: 90, y: 14), control: CGPoint(x: 72, y: 12))
            }.stroke(outline, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            Circle().fill(Palette.butter).frame(width: 6, height: 6).position(x: 70, y: 6)
            Circle().fill(Palette.butter).frame(width: 6, height: 6).position(x: 90, y: 14)
            // Little legs
            Path { p in
                for x in stride(from: 34.0, through: 58.0, by: 8.0) {
                    p.move(to: CGPoint(x: x, y: 76)); p.addLine(to: CGPoint(x: x - 2, y: 86))
                }
            }.stroke(outline, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            // Tail fan
            ForEach([-28.0, 0, 28], id: \.self) { angle in
                WobblyBlob(seed: angle, wobble: 0.05).fill(body2)
                    .overlay(WobblyBlob(seed: angle, wobble: 0.05).stroke(outline, lineWidth: 1.6))
                    .frame(width: 14, height: 8)
                    .rotationEffect(.degrees(angle + 250))
                    .position(x: 15, y: 52)
            }
            // Body segments, tail to head
            ForEach(Array([(19.0, 64.0, 15.0), (27.0, 75.0, 20.0), (42.0, 68.0, 26.0)].enumerated()), id: \.offset) { i, s in
                WobblyBlob(seed: Double(i) * 1.3, wobble: 0.04).fill(i % 2 == 0 ? body2 : body1)
                    .overlay(WobblyBlob(seed: Double(i) * 1.3, wobble: 0.04).stroke(outline, lineWidth: 1.8))
                    .frame(width: s.2, height: s.2)
                    .position(x: s.0, y: s.1)
            }
            WobblyBlob(seed: 0.7, wobble: 0.035).fill(body1)
                .overlay(WobblyBlob(seed: 0.7, wobble: 0.035).stroke(outline, lineWidth: 2))
                .frame(width: 50, height: 46)
                .position(x: 62, y: 52)
            Face(eyeGap: 17, eyeSize: 14, cheek: Color(red: 1.0, green: 0.40, blue: 0.52))
                .position(x: 63, y: 48)
        }
        .frame(width: 100, height: 100)
    }
}

/// A smiling little globe with blobby continents.
struct GlobeMascot: View {
    var body: some View {
        ZStack {
            Circle().fill(Palette.sky)
            ZStack {
                WobblyBlob(seed: 1, wobble: 0.14).fill(Palette.mint).frame(width: 30, height: 22).position(x: 28, y: 30)
                WobblyBlob(seed: 3, wobble: 0.16).fill(Palette.mint).frame(width: 24, height: 30).position(x: 76, y: 66)
                WobblyBlob(seed: 5, wobble: 0.12).fill(Palette.mint).frame(width: 18, height: 12).position(x: 30, y: 76)
                WobblyBlob(seed: 2, wobble: 0.1).fill(.white.opacity(0.9)).frame(width: 26, height: 8).position(x: 50, y: 10)
            }
            .clipShape(Circle())
            Circle().stroke(outline, lineWidth: 2.2)
            Circle().trim(from: 0.6, to: 0.75).stroke(.white.opacity(0.8), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .padding(8)
            Face(eyeGap: 22, eyeSize: 15).position(x: 50, y: 50)
        }
        .frame(width: 84, height: 84)
        .frame(width: 100, height: 100)
    }
}

/// A small volcano with rosy cheeks and a puff of cloud.
struct VolcanoMascot: View {
    private let rock = Color(red: 0.96, green: 0.70, blue: 0.55)
    private let lava = Color(red: 1.00, green: 0.48, blue: 0.48)

    var body: some View {
        ZStack {
            // Puffs
            ForEach(Array([(40.0, 16.0, 14.0), (52.0, 10.0, 18.0), (64.0, 17.0, 13.0)].enumerated()), id: \.offset) { i, s in
                WobblyBlob(seed: Double(i), wobble: 0.08).fill(.white)
                    .overlay(WobblyBlob(seed: Double(i), wobble: 0.08).stroke(outline.opacity(0.6), lineWidth: 1.4))
                    .frame(width: s.2, height: s.2).position(x: s.0, y: s.1)
            }
            Sparkle().fill(Palette.butter).frame(width: 10, height: 10).position(x: 82, y: 20)
            VolcanoShape().fill(rock)
            VolcanoShape().stroke(outline, style: StrokeStyle(lineWidth: 2.2, lineJoin: .round))
            LavaCap().fill(lava)
            LavaCap().stroke(outline, style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
            Face(eyeGap: 20, eyeSize: 13).position(x: 50, y: 66)
        }
        .frame(width: 100, height: 100)
    }

    private struct VolcanoShape: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: 8, y: 92))
            p.addQuadCurve(to: CGPoint(x: 36, y: 34), control: CGPoint(x: 22, y: 50))
            p.addQuadCurve(to: CGPoint(x: 64, y: 34), control: CGPoint(x: 50, y: 28))
            p.addQuadCurve(to: CGPoint(x: 92, y: 92), control: CGPoint(x: 78, y: 50))
            p.addQuadCurve(to: CGPoint(x: 8, y: 92), control: CGPoint(x: 50, y: 98))
            return p
        }
    }

    private struct LavaCap: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: 36, y: 34))
            p.addQuadCurve(to: CGPoint(x: 64, y: 34), control: CGPoint(x: 50, y: 28))
            p.addQuadCurve(to: CGPoint(x: 66, y: 44), control: CGPoint(x: 67, y: 38))
            p.addQuadCurve(to: CGPoint(x: 58, y: 46), control: CGPoint(x: 62, y: 50))
            p.addQuadCurve(to: CGPoint(x: 50, y: 42), control: CGPoint(x: 54, y: 40))
            p.addQuadCurve(to: CGPoint(x: 42, y: 50), control: CGPoint(x: 47, y: 52))
            p.addQuadCurve(to: CGPoint(x: 34, y: 42), control: CGPoint(x: 36, y: 50))
            p.addQuadCurve(to: CGPoint(x: 36, y: 34), control: CGPoint(x: 33, y: 37))
            return p
        }
    }
}

/// A little green planet in an explorer's hat, off to find a country.
struct ExplorerMascot: View {
    var body: some View {
        ZStack {
            ZStack {
                Circle().fill(Color(red: 0.99, green: 0.87, blue: 0.62))
                ZStack {
                    WobblyBlob(seed: 2, wobble: 0.15).fill(Color(red: 0.66, green: 0.82, blue: 0.50)).frame(width: 30, height: 20).position(x: 14, y: 58)
                    WobblyBlob(seed: 4, wobble: 0.14).fill(Color(red: 0.66, green: 0.82, blue: 0.50)).frame(width: 26, height: 26).position(x: 66, y: 30)
                }
                .clipShape(Circle())
                Circle().stroke(outline, lineWidth: 2.2)
            }
            .frame(width: 74, height: 74).position(x: 46, y: 58)
            // The hat
            Ellipse().fill(Color(red: 0.80, green: 0.62, blue: 0.42)).overlay(Ellipse().stroke(outline, lineWidth: 2))
                .frame(width: 68, height: 14).rotationEffect(.degrees(-6)).position(x: 46, y: 28)
            Path { p in
                p.move(to: CGPoint(x: 27, y: 28)); p.addQuadCurve(to: CGPoint(x: 43, y: 7), control: CGPoint(x: 27, y: 8))
                p.addQuadCurve(to: CGPoint(x: 64, y: 24), control: CGPoint(x: 62, y: 6)); p.closeSubpath()
            }
            .fill(Color(red: 0.86, green: 0.69, blue: 0.48))
            Path { p in
                p.move(to: CGPoint(x: 27, y: 28)); p.addQuadCurve(to: CGPoint(x: 43, y: 7), control: CGPoint(x: 27, y: 8))
                p.addQuadCurve(to: CGPoint(x: 64, y: 24), control: CGPoint(x: 62, y: 6))
            }
            .stroke(outline, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            Face(eyeGap: 20, eyeSize: 14).position(x: 44, y: 56)
            // The magnifying glass
            Path { p in p.move(to: CGPoint(x: 80, y: 80)); p.addLine(to: CGPoint(x: 92, y: 94)) }
                .stroke(outline, style: StrokeStyle(lineWidth: 5, lineCap: .round))
            Circle().fill(.white.opacity(0.75)).overlay(Circle().stroke(outline, lineWidth: 3)).frame(width: 24, height: 24).position(x: 74, y: 72)
            Text("?").font(.system(size: 15, weight: .black, design: .rounded)).foregroundStyle(Palette.ink).position(x: 74, y: 72)
        }
        .frame(width: 100, height: 100)
    }
}

/// A cheerful clapperboard with popcorn flying.
struct ClapperMascot: View {
    private let slate = Color(red: 0.63, green: 0.58, blue: 0.86)

    private func stripes(_ width: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3).fill(.white)
            HStack(spacing: 8) { ForEach(0..<5, id: \.self) { _ in Rectangle().fill(Palette.ink.opacity(0.8)).frame(width: 8, height: 26).rotationEffect(.degrees(28)) } }
        }
        .frame(width: width, height: 14).clipShape(RoundedRectangle(cornerRadius: 3))
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(outline, lineWidth: 2))
    }

    var body: some View {
        ZStack {
            WobblyRect(corner: 10, seed: 2).fill(slate).frame(width: 78, height: 50).position(x: 50, y: 68)
            WobblyRect(corner: 10, seed: 2).stroke(outline, lineWidth: 2.2).frame(width: 78, height: 50).position(x: 50, y: 68)
            stripes(78).position(x: 50, y: 42)
            stripes(78).rotationEffect(.degrees(-18), anchor: .leading).position(x: 50, y: 30)
            Face(eyeGap: 22, eyeSize: 14).position(x: 50, y: 65)
            ForEach(Array([(82.0, 18.0, 11.0), (93.0, 34.0, 9.0), (66.0, 6.0, 8.0)].enumerated()), id: \.offset) { i, s in
                WobblyBlob(seed: Double(i) + 1, wobble: 0.16).fill(Color(red: 1, green: 0.95, blue: 0.75))
                    .overlay(WobblyBlob(seed: Double(i) + 1, wobble: 0.16).stroke(outline, lineWidth: 1.5))
                    .frame(width: s.2, height: s.2).position(x: s.0, y: s.1)
            }
        }
        .frame(width: 100, height: 100)
    }
}

/// A plump dictionary with a bookmark, thinking of a word.
struct BookMascot: View {
    private let cover = Color(red: 0.98, green: 0.70, blue: 0.45)

    var body: some View {
        ZStack {
            WobblyRect(corner: 9, seed: 5).fill(.white).frame(width: 66, height: 74).position(x: 56, y: 58)
            WobblyRect(corner: 9, seed: 5).stroke(outline, lineWidth: 2).frame(width: 66, height: 74).position(x: 56, y: 58)
            Path { p in for y in [86.0, 90.0] { p.move(to: CGPoint(x: 30, y: y)); p.addLine(to: CGPoint(x: 84, y: y)) } }
                .stroke(outline.opacity(0.35), lineWidth: 1.2)
            WobblyRect(corner: 9, seed: 3).fill(cover).frame(width: 68, height: 70).position(x: 48, y: 53)
            WobblyRect(corner: 9, seed: 3).stroke(outline, lineWidth: 2.2).frame(width: 68, height: 70).position(x: 48, y: 53)
            Path { p in p.move(to: CGPoint(x: 23, y: 20)); p.addLine(to: CGPoint(x: 23, y: 86)) }.stroke(outline.opacity(0.5), lineWidth: 1.6)
            Path { p in
                p.move(to: CGPoint(x: 66, y: 18)); p.addLine(to: CGPoint(x: 66, y: 40)); p.addLine(to: CGPoint(x: 71, y: 35)); p.addLine(to: CGPoint(x: 76, y: 40)); p.addLine(to: CGPoint(x: 76, y: 18))
            }
            .fill(Palette.blush)
            Text("Aa").font(.system(size: 15, weight: .black, design: .rounded)).foregroundStyle(Palette.ink.opacity(0.75)).position(x: 40, y: 31)
            Face(eyeGap: 20, eyeSize: 14).position(x: 50, y: 56)
            Sparkle().fill(Palette.butter).frame(width: 14, height: 14).position(x: 90, y: 14)
        }
        .frame(width: 100, height: 100)
    }
}

/// A chubby pencil with a pink eraser hat, ready for a pop quiz.
struct PencilMascot: View {
    private let wood = Color(red: 1.00, green: 0.84, blue: 0.40)
    private let shave = Color(red: 0.98, green: 0.86, blue: 0.70)

    var body: some View {
        ZStack {
            // Eraser and its metal band.
            WobblyRect(corner: 10, seed: 2).fill(Palette.blush).frame(width: 44, height: 20).position(x: 50, y: 14)
            WobblyRect(corner: 10, seed: 2).stroke(outline, lineWidth: 2).frame(width: 44, height: 20).position(x: 50, y: 14)
            WobblyRect(corner: 3, seed: 4).fill(Color(red: 0.84, green: 0.86, blue: 0.92)).frame(width: 46, height: 10).position(x: 50, y: 27)
            WobblyRect(corner: 3, seed: 4).stroke(outline, lineWidth: 1.8).frame(width: 46, height: 10).position(x: 50, y: 27)
            // Body.
            WobblyRect(corner: 6, seed: 6).fill(wood).frame(width: 44, height: 46).position(x: 50, y: 54)
            WobblyRect(corner: 6, seed: 6).stroke(outline, lineWidth: 2.2).frame(width: 44, height: 46).position(x: 50, y: 54)
            Path { p in for x in [42.0, 58.0] { p.move(to: CGPoint(x: x, y: 33)); p.addLine(to: CGPoint(x: x, y: 76)) } }
                .stroke(outline.opacity(0.25), lineWidth: 1.4)
            // Sharpened tip.
            Path { p in p.move(to: CGPoint(x: 28, y: 77)); p.addLine(to: CGPoint(x: 72, y: 77)); p.addLine(to: CGPoint(x: 50, y: 97)); p.closeSubpath() }
                .fill(shave)
            Path { p in p.move(to: CGPoint(x: 28, y: 77)); p.addLine(to: CGPoint(x: 72, y: 77)); p.addLine(to: CGPoint(x: 50, y: 97)); p.closeSubpath() }
                .stroke(outline, style: StrokeStyle(lineWidth: 2.2, lineJoin: .round))
            Path { p in p.move(to: CGPoint(x: 45, y: 90)); p.addLine(to: CGPoint(x: 55, y: 90)); p.addLine(to: CGPoint(x: 50, y: 97)); p.closeSubpath() }
                .fill(Palette.ink)
            Face(eyeGap: 16, eyeSize: 12).position(x: 50, y: 54)
            Sparkle().fill(Palette.butter).frame(width: 14, height: 14).position(x: 85, y: 20)
            Text("A+").font(.system(size: 12, weight: .black, design: .rounded)).foregroundStyle(Palette.blush)
                .rotationEffect(.degrees(-12)).position(x: 16, y: 40)
        }
        .frame(width: 100, height: 100)
    }
}

/// Dles: a stack of letter tiles, the middle one smiling, with a sparkle. Fits any of the many dles.
struct TilesMascot: View {
    var body: some View {
        ZStack {
            Ellipse().fill(Palette.ink.opacity(0.12)).frame(width: 70, height: 10).position(x: 50, y: 94)
            ForEach(Array([(Palette.butter, -11.0, 24.0, 30.0), (Palette.mint, 9.0, 76.0, 34.0)].enumerated()), id: \.offset) { i, t in
                RoundedRectangle(cornerRadius: 7).fill(t.0)
                    .overlay(WobblyRect(corner: 7, seed: Double(i) + 2).stroke(outline, style: StrokeStyle(lineWidth: 2.2, lineCap: .round)))
                    .frame(width: 30, height: 30).rotationEffect(.degrees(t.1)).position(x: t.2, y: t.3)
            }
            RoundedRectangle(cornerRadius: 10).fill(Palette.lavender)
                .overlay(WobblyRect(corner: 10, seed: 5).stroke(outline, style: StrokeStyle(lineWidth: 2.6, lineCap: .round)))
                .frame(width: 58, height: 58).rotationEffect(.degrees(3)).position(x: 50, y: 60)
            Face(eyeGap: 16, eyeSize: 11).position(x: 50, y: 60)
            Sparkle().fill(Palette.sky).frame(width: 14, height: 14).position(x: 86, y: 70)
        }
        .frame(width: 100, height: 100)
    }
}

/// Draws a mascot at any size.
struct Mascot: View {
    var game: Game
    var size: CGFloat = 80

    var body: some View {
        Group {
            switch game {
            case .krillion: KrillMascot()
            case .maptap: GlobeMascot()
            case .kabloom: VolcanoMascot()
            case .globle: ExplorerMascot()
            case .framed: ClapperMascot()
            case .contexto: BookMascot()
            case .popquiz: PencilMascot()
            case .dles: TilesMascot()
            }
        }
        .scaleEffect(size / 100)
        .frame(width: size, height: size)
    }
}

// MARK: - Club icon (generic: no game mascots, so it fits any game we add)

/// A wobbly speech bubble with a tail, drawn in a 100×100 space.
struct SpeechBubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let sx = r.width / 100, sy = r.height / 100
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var path = Path()
        path.move(to: p(22, 12))
        path.addCurve(to: p(80, 13), control1: p(38, 7), control2: p(64, 6))
        path.addCurve(to: p(95, 44), control1: p(93, 18), control2: p(97, 32))
        path.addCurve(to: p(74, 74), control1: p(94, 60), control2: p(88, 72))
        path.addCurve(to: p(46, 77), control1: p(64, 77), control2: p(55, 78))
        path.addQuadCurve(to: p(24, 94), control: p(34, 88))      // the tail
        path.addQuadCurve(to: p(30, 74), control: p(30, 84))
        path.addCurve(to: p(5, 44), control1: p(13, 70), control2: p(4, 58))
        path.addCurve(to: p(22, 12), control1: p(6, 28), control2: p(11, 16))
        path.closeSubpath()
        return path
    }
}

/// A doodled five-point star.
struct DoodleStar: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let outer = min(r.width, r.height) / 2, inner = outer * 0.48
        var path = Path()
        for i in 0..<10 {
            let a = -Double.pi / 2 + Double(i) * .pi / 5
            let rad = i % 2 == 0 ? outer : inner
            let pt = CGPoint(x: c.x + rad * CGFloat(cos(a)), y: c.y + rad * CGFloat(sin(a)))
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

/// A little rounded die showing five.
struct DoodleDie: View {
    var size: CGFloat
    var body: some View {
        let dot = size * 0.16
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous).fill(.white)
            WobblyRect(corner: size * 0.24, seed: 3).stroke(outline, style: StrokeStyle(lineWidth: size * 0.06, lineCap: .round))
            ForEach(Array([(-1.0, -1.0), (1, -1), (0, 0), (-1, 1), (1, 1)].enumerated()), id: \.offset) { _, d in
                Circle().fill(Palette.ink).frame(width: dot, height: dot)
                    .offset(x: CGFloat(d.0) * size * 0.24, y: CGFloat(d.1) * size * 0.24)
            }
        }
        .frame(width: size, height: size)
    }
}

/// The app and drawer icon: a friendly doodled chat bubble with a die, a star and sparkles.
struct IconArt: View {
    var width: CGFloat = 1024
    var height: CGFloat = 1024

    var body: some View {
        let s = min(width, height)
        let line = s * 0.018
        ZStack {
            LinearGradient(colors: [Color(red: 1.0, green: 0.84, blue: 0.89), Color(red: 0.84, green: 0.84, blue: 1.0)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            WobblyBlob(seed: 4, wobble: 0.05).fill(Palette.butter.opacity(0.35))
                .frame(width: s * 0.9, height: s * 0.8).offset(x: s * 0.05, y: s * 0.06)
            FloatingBits(phase: 2, count: 9, tint: .white)
            // The bubble, drawn twice for a sketchy outline.
            ZStack {
                SpeechBubbleShape().fill(.white)
                SpeechBubbleShape().stroke(outline, style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
                SpeechBubbleShape().stroke(outline.opacity(0.3), style: StrokeStyle(lineWidth: line * 0.5, lineCap: .round))
                    .offset(x: s * 0.006, y: -s * 0.005)
                Face(eyeGap: 30, eyeSize: 22, cheek: Palette.blush)
                    .scaleEffect(s / 200)
                    .offset(y: -s * 0.05)
            }
            .frame(width: s * 0.66, height: s * 0.62)
            .offset(x: -s * 0.02, y: s * 0.02)
            DoodleDie(size: s * 0.2).rotationEffect(.degrees(-14)).offset(x: s * 0.3, y: s * 0.27)
            DoodleStar().fill(Palette.butter).overlay(DoodleStar().stroke(outline, style: StrokeStyle(lineWidth: line * 0.8, lineJoin: .round)))
                .frame(width: s * 0.2, height: s * 0.2).rotationEffect(.degrees(12)).offset(x: s * 0.31, y: -s * 0.3)
            Sparkle().fill(Palette.mint).frame(width: s * 0.1, height: s * 0.1).offset(x: -s * 0.36, y: -s * 0.3)
            Sparkle().fill(Palette.sky).frame(width: s * 0.07, height: s * 0.07).offset(x: -s * 0.34, y: s * 0.32)
            Circle().fill(Palette.blush).frame(width: s * 0.05, height: s * 0.05).offset(x: s * 0.12, y: -s * 0.4)
        }
        .frame(width: width, height: height)
    }
}
