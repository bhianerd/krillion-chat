import XCTest

/// Films a new friend's first few minutes in the real Messages app: find Daily Doodle Club, save a
/// name, play MapTap and send the score (testFirstMinutes); then the card pack (testCards). Every touch is noted with its time and
/// place in taps.jsonl, so the edit can draw tap markers and captions.
final class HowToTests: XCTestCase {
    private let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
    private let club = XCUIApplication(bundleIdentifier: "com.bhianerd.krillionchat.messages")
    private let out = URL(fileURLWithPath: ProcessInfo.processInfo.environment["HOWTO_OUT"] ?? NSTemporaryDirectory())

    func testFirstMinutes() {
        continueAfterFailure = false
        openWithName()

        // Today's game.
        let play = wait("Play MapTap")
        for _ in 0..<10 where play.frame.maxY > 800 { drag(from: (200, 700), to: (200, 380)); sleep(1) }
        sleep(1); beat("games"); shot("09-games")
        tap(play); sleep(5); beat("playing")
        let send = wait("Send", 120)
        sleep(2); beat("got"); shot("11-got")
        tap(send); beat("staged"); sleep(6); shot("12-staged")
        sendStaged(); sleep(5); beat("sent"); shot("13-sent")
        sleep(3); beat("end")
    }

    /// The free pack, a card played on a friend, and the friend marking it done.
    func testCards() {
        continueAfterFailure = false
        // XCTest cancels an app's own box as an interruption unless a monitor deals with it.
        addUIInterruptionMonitor(withDescription: "the app's own boxes") { [weak self] box in
            guard let self, !self.named else { return true }
            self.fillName(box)
            return true
        }
        openWithName()
        beat("home"); shot("20-home")
        freePack()
    }

    private func openWithName() {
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
    }

    private func freePack() {
        let pals = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pixel Pals'")).firstMatch
        XCTAssert(pals.waitForExistence(timeout: 15), "no free pack")
        tap(pals); sleep(2)
        let pack = wait("Open Pixel Pals")
        reveal(pack); beat("pack"); tap(pack); sleep(3); beat("opened"); shot("21-five")
        let options = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Common: ' OR label BEGINSWITH 'Rare: ' OR label BEGINSWITH 'Legendary: '"))
        XCTAssert(options.firstMatch.waitForExistence(timeout: 15), "no cards")
        let pick = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pick '")).firstMatch
        reveal(pick)
        // Reply cards can't be played first, so pick two favor cards.
        let replies = ["Rain Check", "Pass", "Return to Sender", "Budget Cut", "Buddy System", "Trade", "Veto", "Camera Off", "Time Limit", "Night In"]
        let labels = options.allElementsBoundByIndex.map(\.label)
        let favors = labels.indices.filter { i in !replies.contains { labels[i].hasSuffix(": " + $0) } }
        XCTAssert(favors.count > 1, "not enough favor cards: \(labels)")
        for i in favors.suffix(2) { tap(options.element(boundBy: i)); sleep(1); tap(pick); sleep(1) }
        beat("picked"); shot("22-picked")
        tap(wait("Keep both")); sleep(4); beat("kept"); shot("23-kept")
        let ask = wait("Type a name")
        for _ in 0..<8 where ask.frame.maxY > 800 { drag(from: (380, 640), to: (380, 400)); sleep(1) }
        beat("ask"); shot("24-ask"); tap(ask); sleep(3)
        // Messages owns the box, so reach it there: through the app it counts as an interruption.
        let box = messages.alerts["Who owes you this?"].firstMatch
        XCTAssert(box.waitForExistence(timeout: 10), "no name box")
        let lenient = XCTExpectedFailure.Options()
        lenient.isStrict = false
        XCTExpectFailure("the monitor filled the box first", options: lenient) { fillName(box) }
        sleep(6); beat("card-staged"); shot("26-staged")
        sendStaged(); sleep(5); beat("card-sent"); shot("27-sent")

        // The friend's side: the simulator's second chat gets the bubble if it mirrors the first.
        let bubbles = messages.links.matching(NSPredicate(format: "label CONTAINS[c] 'Mia'"))
        XCTAssert(bubbles.firstMatch.waitForExistence(timeout: 10), "no card bubble: \(messages.links.allElementsBoundByIndex.map(\.label))")
        let f = bubbles.allElementsBoundByIndex.map(\.frame).max { $0.maxY < $1.maxY }!
        note("tap", f.midX, f.minY + 60); point(f.midX, f.minY + 60).tap()
        sleep(6); beat("friend"); shot("30-friend")
        let done = wait("cardDone")
        if done.frame.maxY > 830 { pullUp() }
        for _ in 0..<5 where done.frame.maxY > 820 { drag(from: (380, 640), to: (380, 470)); sleep(1) }
        beat("friend-full"); shot("31-friend-full")
        tap(done); sleep(6); beat("done-staged"); shot("32-done")
        sendStaged(); sleep(5); beat("done-sent"); shot("33-done-sent")
        sleep(3); beat("end")
    }

    /// Plays the same card again and again, each time from a fresh start of Messages.
    func testRepeat() {
        testCards()
        continueAfterFailure = true
        for i in 1...18 {
            friend = ["Bea", "Mia", "Mia"][i % 3]
            messages.terminate(); sleep(2); messages.launch()
            let add = messages.buttons["add"].firstMatch
            if !add.waitForExistence(timeout: 15) { messages.cells.element(boundBy: 0).tap() }
            guard add.waitForExistence(timeout: 20) else { beat("\(i) no chat"); continue }
            sleep(2); tap(add); sleep(3)
            let cell = messages.cells.matching(NSPredicate(format: "identifier CONTAINS 'krillionchat'")).firstMatch
            for _ in 0..<3 where !(cell.exists && cell.frame.maxY < 850 && cell.frame.height > 0) { drag(from: (160, 700), to: (160, 420)); sleep(2) }
            guard cell.exists else { beat("\(i) no app"); continue }
            tap(cell); sleep(6); pullUp()
            let shelf = club.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Card collection'")).firstMatch
            guard shelf.waitForExistence(timeout: 40) else { beat("\(i) no shelf"); shot("\(i)-stuck"); continue }
            sleep(1); tap(shelf); sleep(1)
            let mine = club.buttons.matching(NSPredicate(format: "label ENDSWITH ' copies' AND label CONTAINS 'owes you'")).firstMatch
            guard mine.waitForExistence(timeout: 10) else { beat("\(i) no card"); shot("\(i)-stuck"); continue }
            tap(mine); sleep(1)
            let undo = club.buttons["Undo play"].firstMatch
            if undo.exists { reveal(undo); tap(undo); sleep(1) }
            let ask = club.buttons["Type a name"].firstMatch
            guard ask.waitForExistence(timeout: 5) else { beat("\(i) no ask"); shot("\(i)-stuck"); continue }
            reveal(ask); tap(ask); sleep(2)
            let box = messages.alerts["Who owes you this?"].firstMatch
            named = false
            guard box.waitForExistence(timeout: 8) else { beat("\(i) no box"); shot("\(i)-stuck"); continue }
            let lenient = XCTExpectedFailure.Options(); lenient.isStrict = false
            XCTExpectFailure("the monitor filled the box first", options: lenient) { fillName(box) }
            sleep(6); shot(String(format: "r%02d-%@", i, friend)); beat("\(i) staged")
            sendStaged(); sleep(3)
        }
    }

    private var named = false
    private var friend = "Mia"

    private func fillName(_ box: XCUIElement) {
        let field = box.textFields.firstMatch
        for letter in friend.map(String.init) { field.typeText(letter); usleep(250_000) }
        sleep(1); beat("typed"); shot("25-typed")
        let send = box.buttons["Send"].firstMatch
        note("tap", send.frame.midX, send.frame.midY)
        named = true
        send.tap()
    }

    /// The blue arrow, when the app has put a bubble in the message box.
    private func sendStaged() {
        let arrow = messages.buttons.matching(NSPredicate(format: "identifier == 'sendButton' OR label == 'Send' OR label == 'send'")).firstMatch
        // Messages may send it straight away instead.
        guard arrow.waitForExistence(timeout: 8) else { beat("no-arrow"); return }
        tap(arrow)
    }

    /// Gets a cold simulator's Messages and test tools going before the camera rolls.
    func testWarmUp() {
        messages.launch()
        let add = messages.buttons["add"].firstMatch
        if !add.waitForExistence(timeout: 30) { messages.cells.element(boundBy: 0).tap() }
        _ = add.waitForExistence(timeout: 30)
        let tip = messages.buttons["Continue"].firstMatch   // the keyboard's swipe-typing tip
        if tip.waitForExistence(timeout: 8) { tip.tap(); sleep(2) }
        messages.terminate()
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
