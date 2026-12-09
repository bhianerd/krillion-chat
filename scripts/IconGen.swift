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
            for state in sampleStates() {
                write(ScoreCard.CardView(state: state.0, expected: state.1), width: 1200, height: 800,
                      to: "\(previewDir)/card-\(state.0.game.rawValue)-\(state.0.players.count)of\(state.1).png", renderScale: 2)
            }
        }
    }

    static func sampleStates() -> [(GameState, Int)] {
        let p = { (id: String, n: String, s: Int) in GameState.Player(id: id, name: n, score: s) }
        return [
            (GameState(game: .krillion, day: "#71", players: [p("a", "Abs", 412)]), 3),
            (GameState(game: .maptap, day: "December 8", players: [p("a", "Abs", 812), p("b", "Sam", 760)]), 2),
            (GameState(game: .kabloom, day: "2026-12-08", players: [p("a", "Abs", 5), p("b", "Sam", 6), p("c", "Riya", 6)]), 3),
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
