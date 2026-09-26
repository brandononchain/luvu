import UIKit
import Messages
import SwiftUI
import LuvuCore

final class MessagesViewController: MSMessagesAppViewController {
    private var host: UIHostingController<MessagesRootView>?

    override func viewDidLoad() {
        super.viewDidLoad()

        let root = MessagesRootView { [weak self] title in
            self?.sendSharedItem(title: title)
        }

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

    private func sendSharedItem(title: String) {
        guard let conversation = activeConversation else { return }

        let layout = MSMessageTemplateLayout()
        layout.caption = title
        layout.subcaption = "Added to us ♡"

        let message = MSMessage(session: MSSession())
        message.layout = layout

        conversation.insert(message)
    }
}
