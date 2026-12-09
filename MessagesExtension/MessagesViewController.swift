@preconcurrency import Messages
import SwiftUI
import UIKit

final class MessagesViewController: MSMessagesAppViewController {
    private let model = AppModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        model.requestStyle = { [weak self] style in
            guard let self, self.presentationStyle != style else { return }
            self.requestPresentationStyle(style)
        }
        model.sendScore = { [weak self] capture in self?.sendScore(capture) }
        model.openExternally = { [weak self] url in self?.extensionContext?.open(url) }

        let host = UIHostingController(rootView: RootView(model: model))
        host.view.backgroundColor = .clear
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
    }

    // MARK: - Conversation lifecycle

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        model.presentationStyle = presentationStyle
        load(conversation, message: conversation.selectedMessage)
    }

    /// A game bubble was tapped while the app was already open.
    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        super.didSelect(message, conversation: conversation)
        load(conversation, message: message)
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.willTransition(to: presentationStyle)
        model.presentationStyle = presentationStyle
    }

    private func load(_ conversation: MSConversation, message: MSMessage?) {
        model.deviceID = conversation.localParticipantIdentifier.uuidString
        model.chatSize = conversation.remoteParticipantIdentifiers.count + 1
        model.showGame(message?.url.flatMap(GameLink.state(from:)))
        if message != nil && model.screen == .scores { requestPresentationStyle(.expanded) }
    }

    // MARK: - Sending

    private func sendScore(_ capture: Capture) {
        guard let conversation = activeConversation else { return }
        let tapped = model.game?.game == capture.game ? model.game : nil
        // A typed-in score has no day of its own: keep the tapped game's day, or use today.
        let day = capture.day ?? tapped?.day ?? capture.game.todayKey()

        // Add to the tapped game if it's the same game and day; otherwise this starts a new one.
        let continuing = tapped?.day == day
        var state = continuing ? tapped! : GameState(game: capture.game, day: day)
        state.record(.init(id: model.localID, name: model.displayName, score: capture.score, rounds: capture.rounds, marks: capture.marks))

        let expected = max(model.chatSize, state.players.count)
        let waiting = state.waitingCount(expected: expected)

        let roster = state.ranked.map { "\($0.name):\($0.score)\($0.marks.map { ":" + $0 } ?? "")" }.joined(separator: ",")
        testLog.notice("sent title=\(state.title, privacy: .public) players=\(roster, privacy: .public) waiting=\(waiting, privacy: .public) winner=\(waiting == 0 ? state.winnerLine : "-", privacy: .public)")

        let layout = MSMessageTemplateLayout()
        layout.image = ScoreCard.image(state: state, expected: expected)
        if waiting == 0 {
            layout.caption = state.winnerLine
            layout.subcaption = "Tap to see everyone's scores"
        } else {
            layout.caption = "\(state.title) · \(state.players.count) of \(expected) played"
            layout.subcaption = "Haven't played? Tap to take your turn"
        }

        // Same session = the bubble updates in place instead of stacking up.
        let session = (continuing ? conversation.selectedMessage?.session : nil) ?? MSSession()
        let message = MSMessage(session: session)
        message.layout = layout
        // Friends without the app get a link that opens the game's site in their browser.
        message.url = GameLink.url(for: state)
        message.summaryText = "\(model.displayName) \(state.game.playedVerb) \(state.title). Your turn!"

        conversation.send(message) { [weak self] error in
            guard error != nil else { return }
            // Sending straight away can be refused; put it in the text field so the user can tap send.
            DispatchQueue.main.async { self?.activeConversation?.insert(message, completionHandler: nil) }
        }

        model.showGame(state)
        requestPresentationStyle(.compact)
    }
}
