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
        model.sendScore = { [weak self] result in self?.sendScore(result) }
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
        model.localID = conversation.localParticipantIdentifier.uuidString
        model.chatSize = conversation.remoteParticipantIdentifiers.count + 1
        model.showGame(message?.url.flatMap(KrillionLink.state(from:)))
        if message != nil && model.screen == .scores { requestPresentationStyle(.expanded) }
    }

    // MARK: - Sending

    private func sendScore(_ result: ShareParser.Result) {
        guard let conversation = activeConversation else { return }
        // A typed-in score has no dive number: keep the tapped game's day if there is one.
        let day = result.dive.map { GameState.dayKey(dive: $0) } ?? model.game?.day ?? GameState.dayKey(dive: nil)

        // Add to the tapped game if it's the same dive; otherwise this starts a new game.
        let continuing = model.game?.day == day
        var state = continuing ? model.game! : GameState(day: day)
        state.record(.init(id: model.localID, name: model.displayName, score: result.score))

        let expected = max(model.chatSize, state.players.count)
        let waiting = state.waitingCount(expected: expected)

        let layout = MSMessageTemplateLayout()
        layout.image = ScoreCard.image(state: state, expected: expected)
        if waiting == 0, let top = state.ranked.first {
            layout.caption = "\(top.name) wins \(state.title)"
            layout.subcaption = "Tap to see everyone's dive"
        } else {
            layout.caption = "\(state.title) · \(state.players.count) of \(expected) played"
            layout.subcaption = "Haven't played? Tap to take your turn"
        }

        // Same session = the bubble updates in place instead of stacking up.
        let session = (continuing ? conversation.selectedMessage?.session : nil) ?? MSSession()
        let message = MSMessage(session: session)
        message.layout = layout
        // Friends without the app get a link that opens today's dive in their browser.
        message.url = KrillionLink.url(for: state)
        message.summaryText = "\(model.displayName) finished \(state.title). Your turn!"

        conversation.send(message) { [weak self] error in
            guard error != nil else { return }
            // Sending straight away can be refused; put it in the text field so the user can tap send.
            DispatchQueue.main.async { self?.activeConversation?.insert(message, completionHandler: nil) }
        }

        model.showGame(state)
        requestPresentationStyle(.compact)
    }
}
