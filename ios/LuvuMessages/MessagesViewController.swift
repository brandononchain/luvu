import UIKit
import Messages
import SwiftUI
import LuvuCore

final class MessagesViewController: MSMessagesAppViewController {
    private var host: UIHostingController<AnyView>?
    private var pendingDraft: String?
    private var pendingEditItemID: UUID?

    override var messageTintColor: UIColor? {
        UIColor(
            red: 252.0 / 255.0,
            green: 249.0 / 255.0,
            blue: 244.0 / 255.0,
            alpha: 1
        )
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        installHost()
        render(conversation: activeConversation)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        render(conversation: conversation)
    }

    override func didTransition(
        to presentationStyle: MSMessagesAppPresentationStyle
    ) {
        super.didTransition(to: presentationStyle)
        render(conversation: activeConversation)
    }

    override func contentSizeThatFits(_ size: CGSize) -> CGSize {
        guard presentationStyle == .transcript else {
            return super.contentSizeThatFits(size)
        }

        return CGSize(
            width: min(size.width, 320),
            height: min(size.height, 214)
        )
    }

    private func installHost() {
        let host = UIHostingController(rootView: AnyView(EmptyView()))
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false

        addChild(host)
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

    private func render(conversation: MSConversation?) {
        guard let host else { return }

        switch presentationStyle {
        case .compact:
            host.rootView = AnyView(
                MessagesCompactView(
                    onExpand: { [weak self] in
                        self?.requestPresentationStyle(.expanded)
                    },
                    onExpandWithDraft: { [weak self] draft in
                        self?.pendingDraft = draft
                        self?.requestPresentationStyle(.expanded)
                    }
                )
            )

        case .expanded:
            let initialText = pendingDraft ?? ""
            let editingItemID = pendingEditItemID
            pendingDraft = nil
            pendingEditItemID = nil

            host.rootView = AnyView(
                MessagesRootView(
                    initialText: initialText,
                    editingItemID: editingItemID,
                    onSendCard: { [weak self] id, title in
                        self?.insertLiveSharedItem(
                            id: id,
                            title: title
                        )
                    },
                    onOpenApp: { [weak self] in
                        self?.openMainApp(
                            LuvuDeepLink.capture(nil).url
                        )
                    },
                    onEditSaved: { [weak self] in
                        self?.requestPresentationStyle(
                            .compact
                        )
                    }
                )
            )

        case .transcript:
            host.rootView = transcriptRoot(conversation: conversation)

        @unknown default:
            host.rootView = AnyView(EmptyView())
        }
    }

    private func transcriptRoot(conversation: MSConversation?) -> AnyView {
        guard
            let message = conversation?.selectedMessage,
            let url = message.url,
            let link = LuvuDeepLink(url: url)
        else {
            return AnyView(
                TranscriptFallbackView(
                    title: "Shared with luvu",
                    onOpen: { [weak self] in
                        self?.openMainApp(LuvuDeepLink.capture(nil).url)
                    }
                )
            )
        }

        switch link {
        case .sharedItem(let id):
            let fallbackTitle = message.summaryText ?? "Shared with luvu"
            return AnyView(
                TranscriptBubbleView(
                    itemID: id,
                    fallbackTitle: fallbackTitle,
                    onOpen: { [weak self] planID in
                        if let planID {
                            self?.openMainApp(
                                LuvuDeepLink.plan(planID).url
                            )
                        } else {
                            self?.openMainApp(link.url)
                        }
                    },
                    onExpandEdit: { [weak self] title in
                        self?.pendingDraft = title
                        self?.pendingEditItemID = id
                        self?.requestPresentationStyle(
                            .expanded
                        )
                    }
                )
            )

        case .plan, .capture:
            return AnyView(
                TranscriptFallbackView(
                    title: message.summaryText ?? "Shared with luvu",
                    onOpen: { [weak self] in
                        self?.openMainApp(link.url)
                    }
                )
            )
        }
    }

    private func insertLiveSharedItem(id: UUID, title: String) {
        guard let conversation = activeConversation else { return }

        let fallback = MSMessageTemplateLayout()
        fallback.caption = title
        fallback.subcaption = "luvu · shared with us"

        let liveLayout = MSMessageLiveLayout(
            alternateLayout: fallback
        )

        let message = MSMessage(session: MSSession())
        message.layout = liveLayout
        message.url = LuvuDeepLink.sharedItem(id).url
        message.summaryText = title

        conversation.insert(message) { [weak self] error in
            #if DEBUG
            if let error {
                print("luvu live message insertion failed: \(error.localizedDescription)")
            }
            #endif
            guard error == nil else { return }
            // Collapse so the staged luvu card is visible in the compose field,
            // ready to send — the native iMessage app pattern.
            DispatchQueue.main.async {
                self?.requestPresentationStyle(.compact)
            }
        }
    }

    private func openMainApp(_ url: URL) {
        extensionContext?.open(url)
    }
}

private struct TranscriptFallbackView: View {
    let title: String
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54, height: 24)
                    .accessibilityLabel("luvu")
                Spacer()
            }

            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(2)

            Button("Open in luvu", action: onOpen)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(
                    Color(red: 0.361, green: 0.243, blue: 0.227)
                )
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(Color(red: 0.361, green: 0.243, blue: 0.227))
        .background(
            Color(red: 0.988, green: 0.976, blue: 0.957)
        )
        .environment(\.colorScheme, .light)
    }
}
