import XCTest

/// Films a new friend's first few minutes in the real Messages app: find Daily Doodle Club, save a
/// name, play MapTap and send the score. The free pack is filmed separately (testFreePack). Every touch is noted with its time and
/// place in taps.jsonl, so the edit can draw tap markers and captions.
final class HowToTests: XCTestCase {
    private let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
    private let club = XCUIApplication(bundleIdentifier: "com.bhianerd.krillionchat.messages")
    private let out = URL(fileURLWithPath: ProcessInfo.processInfo.environment["HOWTO_OUT"] ?? NSTemporaryDirectory())

    func testFirstMinutes() {
        continueAfterFailure = false
        messages.launch()
        let add = messages.buttons["add"].firstMatch
        if !add.waitForExistence(timeout: 10) {
            shot("00-list")
            messages.cells.element(boundBy: 0).tap()
        }
        XCTAssert(add.waitForExistence(timeout: 20), "no chat")
        sleep(3); beat("chat")
        tap(add); sleep(3); beat("menu"); shot("01-menu")
        let cell = messages.cells.matching(NSPredicate(format: "identifier CONTAINS 'krillionchat'")).firstMatch
        for _ in 0..<3 where !(cell.exists && cell.frame.maxY < 850 && cell.frame.height > 0) {
            drag(from: (160, 700), to: (160, 420)); sleep(2)
        }
        beat("found"); shot("02-found"); sleep(1)
        XCTAssert(cell.exists, "app not in the menu")
        tap(cell)
        let name = club.textFields["testerName"].firstMatch
        XCTAssert(name.waitForExistence(timeout: 60), "no name card")
        sleep(4); beat("drawer"); shot("03-drawer")
        pullUp(); beat("full"); shot("04-full")
        tap(name); sleep(2)
        for letter in ["S", "a", "m"] { name.typeText(letter); usleep(250_000) }
        sleep(1); shot("05-name")
        tap(wait("testerSave")); beat("saved"); sleep(5); shot("06-home")

        // Today's game.
        let play = wait("Play MapTap")
        for _ in 0..<10 where play.frame.maxY > 800 { drag(from: (200, 700), to: (200, 380)); sleep(1) }
        sleep(1); beat("games"); shot("09-games")
        tap(play); sleep(9); beat("playing"); shot("10-playing")
        drag(from: (270, 520), to: (130, 500)); sleep(2)
        drag(from: (250, 480), to: (160, 540)); sleep(2)
        let send = wait("Send", 60)
        sleep(2); beat("got"); shot("11-got")
        tap(send); beat("staged"); sleep(6); shot("12-staged")
        let arrow = messages.buttons.matching(NSPredicate(format: "identifier == 'sendButton' OR label == 'Send' OR label == 'send'")).firstMatch
        XCTAssert(arrow.waitForExistence(timeout: 15), "nothing to send")
        tap(arrow); sleep(5); beat("sent"); shot("13-sent")
        sleep(3); beat("end")
    }

    /// Gets a cold simulator's Messages and test tools going before the camera rolls.
    func testWarmUp() {
        messages.launch()
        _ = messages.buttons["add"].firstMatch.waitForExistence(timeout: 60)
        messages.terminate()
    }

    /// Run after testFirstMinutes, with Daily Doodle Club open at full height on its home screen.
    func testFreePack() {
        continueAfterFailure = false
        // The free pack.
        let pals = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pixel Pals'")).firstMatch
        XCTAssert(pals.waitForExistence(timeout: 15), "no free pack")
        beat("packs"); tap(pals); sleep(2)
        let pack = wait("Open Pixel Pals")
        reveal(pack); tap(pack); sleep(3); beat("opened"); shot("07-four")
        let options = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Common: ' OR label BEGINSWITH 'Rare: ' OR label BEGINSWITH 'Legendary: '"))
        reveal(options.element(boundBy: 2))
        for i in [1, 2, 3] { tap(options.element(boundBy: i)); sleep(1) }
        let keep = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Keep '")).firstMatch
        reveal(keep); beat("keep"); tap(keep); sleep(4); beat("kept"); shot("08-kept")
    }

    override func record(_ issue: XCTIssue) {
        shot("99-fail")
        let tree = messages.debugDescription + "\n==== app\n" + (club.exists ? club.debugDescription : "-")
        try? tree.write(to: out.appendingPathComponent("fail-tree.txt"), atomically: true, encoding: .utf8)
        super.record(issue)
    }

    // MARK: Touches

    private func tap(_ e: XCUIElement) {
        var last = e.frame
        for _ in 0..<6 { usleep(250_000); let now = e.frame; if now == last { break }; last = now }
        note("tap", last.midX, last.midY)
        point(last.midX, last.midY).tap()
        usleep(500_000)
    }

    private func drag(from a: (CGFloat, CGFloat), to b: (CGFloat, CGFloat)) {
        note("drag", a.0, a.1, b.0, b.1)
        point(a.0, a.1).press(forDuration: 0.05, thenDragTo: point(b.0, b.1), withVelocity: 500, thenHoldForDuration: 0.15)
    }

    private func pullUp() {
        let grab = messages.buttons["Sheet Grabber"].firstMatch
        let y = grab.exists ? grab.frame.midY : 545
        note("drag", 201, y, 201, 120)
        point(201, y).press(forDuration: 0.1, thenDragTo: point(201, 90), withVelocity: 700, thenHoldForDuration: 0.1)
        sleep(3)
    }

    private func reveal(_ e: XCUIElement) {
        for _ in 0..<5 where e.frame.maxY > 830 { drag(from: (380, 640), to: (380, 470)); sleep(1) }
    }

    private func wait(_ name: String, _ timeout: TimeInterval = 25) -> XCUIElement {
        let e = club.buttons.matching(NSPredicate(format: "label == %@ OR identifier == %@", name, name)).firstMatch
        XCTAssert(e.waitForExistence(timeout: timeout), "never saw \(name)")
        return e
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        messages.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    // MARK: Notes for the edit

    private func beat(_ name: String) { line("{\"t\":\(Date().timeIntervalSince1970),\"beat\":\"\(name)\"}") }
    private func note(_ kind: String, _ p: CGFloat...) {
        line("{\"t\":\(Date().timeIntervalSince1970),\"kind\":\"\(kind)\",\"p\":[\(p.map { "\(Int($0))" }.joined(separator: ","))]}")
    }
    private func line(_ s: String) {
        let url = out.appendingPathComponent("taps.jsonl")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(Data((s + "\n").utf8)); try? h.close()
        } else { try? (s + "\n").write(to: url, atomically: true, encoding: .utf8) }
    }
    private func shot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: out.appendingPathComponent("\(name).png"))
    }
}
