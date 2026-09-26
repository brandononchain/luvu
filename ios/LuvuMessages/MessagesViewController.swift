import UIKit
import Messages
import SwiftUI
import LuvuCore

final class MessagesViewController: MSMessagesAppViewController {
    private var host: UIHostingController<MessagesRootView>?

    override func viewDidLoad() {
        super.viewDidLoad()

        let root = MessagesRootView(
            onSendCard: { [weak self] id, title in
                self?.sendSharedItem(id: id, title: title)
            },
            onOpenApp: { [weak self] in
                guard let self, let url = URL(string: "luvu://capture") else { return }
                self.extensionContext?.open(url)
            }
        )

        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)

        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        host.didMove(toParent: self)
        self.host = host
    }

    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.didTransition(to: presentationStyle)
        if presentationStyle == .compact {
            requestPresentationStyle(.expanded)
        }
    }

    override func didSelect(
        _ message: MSMessage,
        conversation: MSConversation
    ) {
        guard
            let url = message.url,
            let link = LuvuDeepLink(url: url)
        else { return }

        extensionContext?.open(link.url)
    }

    private func sendSharedItem(id: UUID, title: String) {
        guard let conversation = activeConversation else { return }

        let layout = MSMessageTemplateLayout()
        layout.caption = title
        layout.subcaption = "Added to us ♡"

        let message = MSMessage(session: MSSession())
        message.layout = layout
        message.url = LuvuDeepLink.sharedItem(id).url

        conversation.insert(message)
    }
}
