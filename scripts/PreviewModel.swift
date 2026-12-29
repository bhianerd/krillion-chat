import SwiftUI

/// Stands in for the extension's AppModel, so Pop Quiz can be drawn without Messages.
@MainActor
final class AppModel: ObservableObject {
    enum Style { case compact, expanded }
    @Published var presentationStyle = Style.expanded
    @Published var captured: Capture?
    @Published var newStamps: [Stamp] = []
    let stampBook = StampBook(defaults: UserDefaults(suiteName: "preview")!)
    var hasPlayedThisGame = false
    @Published var chatSize = 2
    var localID: String { "preview" }
    func soFar(_ game: Game) -> GameState? { nil }
    func goHome() {}
    func playedToday(_ game: Game) -> GameState? { nil }
    func send(_ capture: Capture) {}
}
