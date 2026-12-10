import Messages
import SwiftUI
import UIKit

/// Unlocked stickers in the system's own browser: tap to send, or hold and drop one onto a bubble.
/// The pictures in Stickers/ are drawn by scripts/StickerArt.swift.
struct StickerDrawer: UIViewRepresentable {
    let stamps: [Stamp]

    func makeCoordinator() -> Source { Source(stamps) }

    func makeUIView(context: Context) -> MSStickerBrowserView {
        let view = MSStickerBrowserView(frame: .zero, stickerSize: .regular)
        view.dataSource = context.coordinator
        view.backgroundColor = .clear
        view.reloadData()
        return view
    }

    func updateUIView(_ view: MSStickerBrowserView, context: Context) {}

    final class Source: NSObject, MSStickerBrowserViewDataSource {
        private let stickers: [MSSticker]

        init(_ stamps: [Stamp]) {
            stickers = stamps.compactMap { stamp in
                guard let url = Bundle.main.url(forResource: stamp.rawValue, withExtension: "png") else { return nil }
                return try? MSSticker(contentsOfFileURL: url, localizedDescription: stamp.title)
            }
        }

        func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int { stickers.count }
        func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker { stickers[index] }
    }
}
