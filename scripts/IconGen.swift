// Renders the app and iMessage icons from the mascot art in MessagesExtension/Art.swift.
// Run: scripts/make-icons.sh
import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@main
struct IconGen {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        let appIcon = args[1], stickerDir = args[2], previewDir = args.count > 3 ? args[3] : nil
        write(IconArt(width: 1024, height: 1024), width: 1024, height: 1024, to: appIcon)
        // iMessage icon set: name -> pixel size
        let sizes: [(String, Int, Int)] = [
            ("icon-ios-marketing-1024x1024@1x.png", 1024, 1024), ("icon-ios-marketing-1024x768@1x.png", 1024, 768),
            ("icon-ipad-29x29@2x.png", 58, 58), ("icon-ipad-67x50@2x.png", 134, 100), ("icon-ipad-74x55@2x.png", 148, 110),
            ("icon-iphone-29x29@2x.png", 58, 58), ("icon-iphone-29x29@3x.png", 87, 87),
            ("icon-iphone-60x45@2x.png", 120, 90), ("icon-iphone-60x45@3x.png", 180, 135),
            ("icon-universal-27x20@2x.png", 54, 40), ("icon-universal-27x20@3x.png", 81, 60),
            ("icon-universal-32x24@2x.png", 64, 48), ("icon-universal-32x24@3x.png", 96, 72),
        ]
        for (name, w, h) in sizes {
            // Draw big, then let ImageRenderer scale down so small icons stay smooth.
            let scale = max(1, 1024 / Double(max(w, h)))
            let art = IconArt(width: CGFloat(Double(w) * scale), height: CGFloat(Double(h) * scale))
            write(art, width: w, height: h, to: "\(stickerDir)/\(name)", renderScale: 1 / scale)
        }
        if let previewDir {
            for (name, state, expected) in sampleStates() {
                write(ScoreCard.CardView(state: state, expected: expected), width: 1200, height: 800,
                      to: "\(previewDir)/\(name).png", renderScale: 2)
            }
        }
    }

    static func sampleStates() -> [(String, GameState, Int)] {
        let abs = GameState.Player(id: "a", name: "Abs", score: 664, rounds: [85, 68, 65, 80, 47], marks: "💫🙂😐🤗😨")
        let sam = GameState.Player(id: "b", name: "Sam", score: 712, rounds: [92, 55, 71, 88, 60], marks: "🎯😐🙂🤩😬")
        return [
            ("v3-maptap-waiting", GameState(game: .maptap, day: "December 8", players: [abs]), 2),
            ("v3-maptap-done", GameState(game: .maptap, day: "December 8", players: [abs, sam]), 2),
            ("v4-maptap-done-club", {
                var s = GameState(game: .maptap, day: "December 9", players: [sam, abs])
                var club = Club(w: "2026-12-07")
                for (g, d, w) in [(Game.maptap, "December 8", "Sam"), (.krillion, "#146", "Abs"), (.kabloom, "2026-12-08", "Sam"), (.maptap, "December 9", "Sam")] {
                    club.add(.init(game: g, day: d, winners: [w], players: ["Sam", "Abs"]))
                }
                s.club = club
                return s
            }(), 2),
            ("v3-krillion-done", GameState(game: .krillion, day: "#146", players: [
                GameState.Player(id: "a", name: "Abs", score: 375, marks: "🟦🟩🟨🟦🟥🟦🟪"),
                GameState.Player(id: "b", name: "Sam", score: 1042, marks: "🟩🟩🟦🟨🟩🟦🟩")]), 2),
            ("v3-kabloom-done", GameState(game: .kabloom, day: "2026-12-08", players: [GameState.Player(id: "a", name: "Abs", score: 5, marks: "✅✅❌✅✅❌✅"), GameState.Player(id: "b", name: "Sam", score: 6, marks: "✅✅✅✅❌✅✅"), GameState.Player(id: "c", name: "Riya", score: 6, marks: "✅❌✅✅✅✅✅")]), 3),
        ]
    }

    @MainActor
    static func write<V: View>(_ view: V, width: Int, height: Int, to path: String, renderScale: Double = 1) {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
        renderer.scale = renderScale
        guard let src = renderer.cgImage else { fatalError("render failed: \(path)") }
        // Flatten onto an opaque bitmap: App Store icons must have no alpha channel.
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.interpolationQuality = .high
        ctx.setFillColor(CGColor(red: 1, green: 0.95, blue: 0.97, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.draw(src, in: CGRect(x: 0, y: 0, width: width, height: height))
        let out = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, out, nil)
        CGImageDestinationFinalize(dest)
    }
}
