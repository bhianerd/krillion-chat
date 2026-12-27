// Scripted simulator playthrough. scripts/playthrough.sh compiles this with the extension
// sources into a throwaway simulator app, walks the home screen and the card packs, and
// saves each screen to Documents/playthrough.
import SwiftUI
import UIKit

@MainActor var failures: [String] = []
/// A line per step in Documents/playthrough-steps.txt, so a crash shows how far it got.
@MainActor func step(_ line: String) {
    print(line)
    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("playthrough-steps.txt")
    if let handle = try? FileHandle(forWritingTo: url) {
        handle.seekToEndOfFile(); handle.write(Data((line + "\n").utf8)); try? handle.close()
    } else {
        try? (line + "\n").write(to: url, atomically: true, encoding: .utf8)
    }
}
@MainActor func check(_ ok: Bool, _ message: String) {
    step((ok ? "PASS " : "FAIL ") + message)
    if !ok { failures.append(message) }
}

@main
final class Playthrough: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { true }
}

// iOS 27 requires the scene life cycle, so the window comes from a scene delegate.
@objc(PlaythroughScene)
final class PlaythroughScene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        self.window = window
        Task { @MainActor in
            await Script(window: window).run()
            let out = Script.folder.appendingPathComponent("result.txt")
            try? (failures.isEmpty ? "PASS\n" : failures.joined(separator: "\n") + "\n").write(to: out, atomically: true, encoding: .utf8)
            exit(failures.isEmpty ? 0 : 1)
        }
    }
}

@MainActor struct Script {
    let window: UIWindow
    static let folder: URL = {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("playthrough")
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    func shot<V: View>(_ name: String, height: CGFloat = 844, _ view: V) async {
        window.frame = CGRect(x: 0, y: 0, width: 390, height: height)
        let host = UIHostingController(rootView: view.preferredColorScheme(.light))
        window.rootViewController = host
        host.view.frame = window.bounds
        try? await Task.sleep(for: .milliseconds(1300))
        let image = UIGraphicsImageRenderer(bounds: host.view.bounds).image { _ in
            host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true)
        }
        save(image, name)
        step("SHOT " + name)
    }

    func save(_ image: UIImage, _ name: String) {
        try? image.pngData()?.write(to: Self.folder.appendingPathComponent(name + ".png"))
    }

    /// The shelf alone on the home screen's wash, the way it sits under the title.
    func shelf(_ shelf: WinnerShelf) -> some View {
        ScrollView { shelf.padding(16).frame(maxWidth: 520) }
            .background(LinearGradient(colors: [Palette.cream, Palette.lilac], startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    func sheet(_ ids: [Int], _ name: String) {
        let w: CGFloat = 190, h: CGFloat = 264, cols = 5
        let rows = (ids.count + cols - 1) / cols
        let image = UIGraphicsImageRenderer(size: CGSize(width: w * CGFloat(cols), height: h * CGFloat(rows))).image { _ in
            for (n, id) in ids.enumerated() {
                cardImage(id).draw(in: CGRect(x: CGFloat(n % cols) * w, y: CGFloat(n / cols) * h, width: w, height: h))
            }
        }
        save(image, name)
    }

    func run() async {
        UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)
        _ = Self.folder
        step("START")
        let chat = "chat.playthrough"
        let model = AppModel()
        step("model ready")
        model.presentationStyle = .expanded
        model.clubStore = ClubStore(chatKey: chat)
        model.name = "Abs"

        // A phone that has never had a pack gets one free pack in the first chat it opens.
        await shot("01-home-free-pack", height: 2300, RootView(model: model))
        let book = WeeklyPrizes(chat: chat)
        check(book.receipts == [WeeklyPrizes.freebieWeek: -1], "the first chat banks one free pack")
        check(!WeeklyPrizes(chat: "chat.second").grantFreebie(), "a second chat doesn't get another free pack")
        await shot("02-pack-choose", height: 1100, shelf(WinnerShelf(chat: chat) { _, _ in }))

        // Opening shows five different cards from that pack; leaving brings back the same five.
        let five = book.offer(WeeklyPrizes.freebieWeek, pack: 1) ?? []
        check(five.count == 5 && Set(five).count == 5, "a pack offers five different cards")
        check(five.allSatisfy { WeeklyPrizes.pools[1].contains($0) }, "all five come from the opened pack")
        await shot("03-pack-pick", height: 1300, shelf(WinnerShelf(chat: chat) { _, _ in }))
        check(book.offer(WeeklyPrizes.freebieWeek, pack: 3) == five, "coming back shows the same five, even for another pack")
        check(book.choose(WeeklyPrizes.freebieWeek, [five[1], five[2]]) && book.receipts[WeeklyPrizes.freebieWeek] == five[1], "keeping two cards saves them")
        check(book.offers.isEmpty && book.offer(WeeklyPrizes.freebieWeek, pack: 1) == nil, "a kept pack can't be opened again")

        await shot("04-collection-mine", height: 1700, shelf(WinnerShelf(chat: chat, friends: ["Sam", "Kim"], expanded: true, selected: five[1]) { _, _ in }))
        await shot("05-collection-all", height: 2600, shelf(WinnerShelf(chat: chat, expanded: true, showAll: true) { _, _ in }))
        await shot("06-home-after", height: 2300, RootView(model: model))
        model.presentationStyle = .compact
        await shot("07-home-compact", height: 330, RootView(model: model))
        model.presentationStyle = .expanded
        model.showClub()
        await shot("08-club", height: 1200, RootView(model: model))
        model.showStamps()
        await shot("09-stamps", height: 1200, RootView(model: model))
        model.screen = .home

        // Every card, then a played one: its bubble picture and the screen behind it, at each step.
        for start in stride(from: 0, to: 150, by: 30) { sheet(Array(start..<start + 30), "2\(start / 30)-cards-\(start + 1)") }
        for id in Card.deck.indices {
            check(UIImage(named: "Scene\(id)") != nil && cardImage(id).size == CGSize(width: 380, height: 528), "card \(id + 1) renders")
        }
        let sent = CardPlay(card: 42, by: "someone", name: "Abs", to: "Sam")
        let reply = Card.deck.firstIndex { $0.reply }!
        for (name, play) in [("open", sent), ("replied", sent.replying(reply)), ("done", sent.finished())] {
            if let image = CardBubble.image(play) { save(image, "30-bubble-\(name)") }
            check(CardBubble.image(play) != nil, "the \(name) bubble has a picture")
            model.showCard(play)
            await shot("31-card-\(name)", height: 900, RootView(model: model))
        }
        model.deviceID = "someone"
        model.showCard(sent)
        await shot("32-card-sender", height: 900, RootView(model: model))
        let packs = UIGraphicsImageRenderer(size: CGSize(width: 1160, height: 500)).image { _ in
            UIColor(red: 0.2, green: 0.16, blue: 0.27, alpha: 1).setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: 1160, height: 500))
            for i in 0..<4 { UIImage(named: "Pack\(i)")?.draw(in: CGRect(x: 10 + CGFloat(i) * 288, y: 8, width: 278, height: 484)) }
        }
        save(packs, "29-packs-on-dark")
        check((0..<4).allSatisfy { UIImage(named: "Pack\($0)") != nil }, "all four pack wrappers load")
    }
}
