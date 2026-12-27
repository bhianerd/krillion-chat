// Draws a local HTML page to a see-through PNG with the Mac's own WebKit.
// swift Tools/render_page.swift <page.html> <out.png> <width> <height> <pixel width>
import AppKit
import WebKit

let args = CommandLine.arguments
let page = URL(fileURLWithPath: args[1]), out = URL(fileURLWithPath: args[2])
let size = NSRect(x: 0, y: 0, width: Double(args[3])!, height: Double(args[4])!), pixels = Int(args[5])!

final class Shot: NSObject, WKNavigationDelegate {
    func webView(_ view: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let config = WKPDFConfiguration()
            config.rect = size
            config.allowTransparentBackground = true
            view.createPDF(configuration: config) { result in
                guard case .success(let data) = result, let art = NSPDFImageRep(data: data) else { print("No picture: \(result)"); exit(1) }
                let tall = Int(Double(pixels) * size.height / size.width)
                let map = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: tall, bitsPerSample: 8, samplesPerPixel: 4,
                                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: map)
                art.draw(in: NSRect(x: 0, y: 0, width: pixels, height: tall))
                try! map.representation(using: .png, properties: [:])!.write(to: out)
                exit(0)
            }
        }
    }
}
NSApplication.shared.setActivationPolicy(.prohibited)
let shot = Shot(), view = WKWebView(frame: size)
view.navigationDelegate = shot
view.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
DispatchQueue.main.asyncAfter(deadline: .now() + 30) { print("Timed out"); exit(1) }
NSApplication.shared.run()
