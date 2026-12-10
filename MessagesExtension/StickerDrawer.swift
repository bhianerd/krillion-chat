import Messages
import SwiftUI
import UIKit

/// The sticker pack, in the system's own browser: tap to send, or hold and drop one onto a bubble.
/// The pictures in Stickers/ are drawn by scripts/StickerArt.swift.
enum StickerEdition: String, CaseIterable, Identifiable {
    case genZ = "Gen Z Edition", millennial = "Millennial Edition"
    var id: String { rawValue }
    var pack: [(file: String, label: String)] { self == .genZ ? StickerDrawer.genZ : StickerDrawer.millennial }
}

struct StickerDrawer: UIViewRepresentable {
    let edition: StickerEdition

    static let genZ: [(file: String, label: String)] = [
        ("cooked", "I'm cooked"), ("lockedIn", "locked in"), ("crashedOut", "crashed out"), ("mogged", "mogged"),
        ("noCap", "no cap"), ("glazing", "stop glazing"), ("cortisol", "cortisol spike"), ("bedRotting", "bed rotting"),
        ("unc", "unc behavior"), ("whimsy", "whimsy mode"),
    ]
    static let millennial: [(file: String, label: String)] = [
        ("avocado", "avocado toast"), ("adulting", "adulting is hard"), ("yolo", "YOLO"), ("onFleek", "on fleek"),
        ("cantEven", "I can't even"), ("squadGoals", "squad goals"), ("rawr", "rawr XD"), ("pumpkin", "pumpkin spice everything"),
        ("ermahgerd", "ermahgerd"), ("keepCalm", "keep calm and play on"),
    ]

    func makeCoordinator() -> Source { Source(edition) }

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

        init(_ edition: StickerEdition) {
            stickers = edition.pack.compactMap { item in
                guard let url = Bundle.main.url(forResource: item.file, withExtension: "png") else { return nil }
                return try? MSSticker(contentsOfFileURL: url, localizedDescription: item.label)
            }
        }

        func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int { stickers.count }
        func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker { stickers[index] }
    }
}
