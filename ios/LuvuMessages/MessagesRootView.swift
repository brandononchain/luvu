import SwiftUI
import UIKit
import LuvuCore

struct MessagesRootView: View {
    @StateObject private var model: MessagesModel

    let onSendCard: (UUID, String) -> Void
    let onOpenApp: () -> Void
    let onEditSaved: () -> Void

    init(
        initialText: String = "",
        editingItemID: UUID? = nil,
        onSendCard: @escaping (UUID, String) -> Void,
        onOpenApp: @escaping () -> Void,
        onEditSaved: @escaping () -> Void = {}
    ) {
        _model = StateObject(
            wrappedValue: MessagesModel(
                initialText: initialText,
                editingItemID: editingItemID
            )
        )
        self.onSendCard = onSendCard
        self.onOpenApp = onOpenApp
        self.onEditSaved = onEditSaved
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 30)
                    .accessibilityLabel("luvu")

                Spacer()

                Text("for the two of you")
                    .font(.caption)
                    .foregroundStyle(cocoa.opacity(0.58))
            }

            if model.editingItemID == nil && model.isConnected {
                HStack(spacing: 8) {
                    ForEach(MessagesModel.Mode.allCases, id: \.self) { mode in
                        Button(mode.rawValue) {
                            model.mode = mode
                            model.reset()
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(
                            model.mode == mode
                                ? .white
                                : Color(
                                    red: 0.36,
                                    green: 0.24,
                                    blue: 0.23
                                )
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background(
                            model.mode == mode
                                ? Color(
                                    red: 0.36,
                                    green: 0.24,
                                    blue: 0.23
                                )
                                : Color.white.opacity(0.78)
                        )
                        .clipShape(Capsule())
                    }
                }
            }

            switch model.state {
            case .signedOut:
                signedOut

            case .ready:
                capture

            case .loading:
                VStack(spacing: 12) {
                    ProgressView()

                    Text("making sense of it…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(
                    maxWidth: .infinity,
                    minHeight: 110
                )

            case .review(let proposals):
                review(proposals)

            case .agent(let turn):
                agentResult(turn)

            case .error(let message):
                VStack(alignment: .leading, spacing: 12) {
                    Text(message)
                        .font(.subheadline)

                    Button("Try again") {
                        model.reloadSession()
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(cocoa)
        .tint(cocoa)
        .background(ivory.ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .task {
            model.reloadSession()
        }
    }

    private let ivory = Color(red: 0.988, green: 0.976, blue: 0.957)
    private let cocoa = Color(red: 0.361, green: 0.243, blue: 0.227)

    private var signedOut: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(
                "Open luvu once to finish connecting your shared space. Then this works right here in Messages."
            )
            .font(.system(size: 15))

            Button("Finish setup in luvu", action: onOpenApp)
                .buttonStyle(.borderedProminent)
                .tint(
                    Color(
                        red: 0.36,
                        green: 0.24,
                        blue: 0.23
                    )
                )
        }
    }

    private var capture: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(
                model.editingItemID == nil
                    ? (
                        model.mode == .ask
                            ? "Ask about us"
                            : "Add to us"
                    )
                    : "Make a quick change"
            )
                .font(
                    .system(
                        size: 25,
                        weight: .medium,
                        design: .serif
                    )
                )

            HStack(spacing: 10) {
                TextField(
                    model.mode == .ask
                        ? "What do you want to know?"
                        : "Dinner Friday at 7, pick up Ava at 4…",
                    text: $model.text,
                    axis: .vertical
                )
                .lineLimit(1...3)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(.white)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 18
                    )
                )

                Button {
                    Task {
                        let savedEdit = await model.submit()
                        if savedEdit {
                            UINotificationFeedbackGenerator()
                                .notificationOccurred(.success)
                            onEditSaved()
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(
                            .system(
                                size: 17,
                                weight: .bold
                            )
                        )
                        .frame(width: 50, height: 50)
                        .background(
                            Color(
                                red: 0.87,
                                green: 0.65,
                                blue: 0.64
                            )
                        )
                        .foregroundStyle(.white)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 17
                            )
                        )
                }
                .accessibilityLabel("Ask luvu")
                .disabled(
                    model.text
                        .trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                        .isEmpty
                )
            }

            Text(
                model.editingItemID == nil
                    ? (
                        model.mode == .ask
                            ? "luvu uses only the shared context you approved, and never adds anything without you."
                            : "Natural language is enough. You confirm before luvu saves anything."
                    )
                    : "This updates the existing luvu bubble — it won’t create a duplicate."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func agentResult(
        _ turn: LuvuAgentTurn
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(turn.reply)
                    .font(.system(size: 16))
                    .foregroundStyle(
                        Color(
                            red: 0.36,
                            green: 0.24,
                            blue: 0.23
                        )
                    )

                if let clarification = turn.clarificationQuestion,
                   !clarification.isEmpty {
                    Text(clarification)
                        .font(
                            .system(
                                size: 19,
                                weight: .medium,
                                design: .serif
                            )
                        )
                }

                ForEach(
                    Array(turn.proposedActions.enumerated()),
                    id: \.offset
                ) { _, action in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(action.kind.rawValue.capitalized)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)

                            Spacer()

                            Text("\(Int(action.confidence * 100))%")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Text(action.title)
                            .font(.headline)

                        if !action.reason.isEmpty {
                            Text(action.reason)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Button("Add to us") {
                            Task {
                                if let item = await model.confirm(action) {
                                    UINotificationFeedbackGenerator()
                                        .notificationOccurred(.success)
                                    onSendCard(
                                        item.id,
                                        item.title
                                    )
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(
                            Color(
                                red: 0.36,
                                green: 0.24,
                                blue: 0.23
                            )
                        )
                    }
                    .padding(12)
                    .background(.white)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                    )
                }

                Button("Ask something else") {
                    model.reset()
                    model.mode = .ask
                }
                .frame(minHeight: 44)
            }
        }
        .frame(maxHeight: 320)
    }

    private func review(
        _ proposals: [SharedItemProposal]
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Does this look right?")
                    .font(
                        .system(
                            size: 21,
                            weight: .medium,
                            design: .serif
                        )
                    )

                ForEach(proposals) { proposal in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(
                            proposal.title.value
                                ?? "Untitled"
                        )
                        .font(.headline)

                        HStack(spacing: 6) {
                            Text(
                                proposal.kind.value?
                                    .rawValue.capitalized
                                    ?? "Item"
                            )

                            if let startsAt =
                                proposal.startsAt.value {
                                Text("·")
                                Text(
                                    startsAt.formatted(
                                        date: .omitted,
                                        time: .shortened
                                    )
                                )
                            }

                            Spacer()

                            if proposal.needsConfirmation {
                                Image(
                                    systemName:
                                        "exclamationmark.circle"
                                )
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Button("Add to us") {
                            Task {
                                if let item =
                                    await model.confirm(
                                        proposal
                                    ) {
                                    onSendCard(
                                        item.id,
                                        item.title
                                    )
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(
                            Color(
                                red: 0.36,
                                green: 0.24,
                                blue: 0.23
                            )
                        )
                    }
                    .padding(12)
                    .background(.white)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 16
                        )
                    )
                }

                Button(
                    "Change",
                    role: .cancel
                ) {
                    model.reset()
                }
                .frame(minHeight: 44)
            }
        }
        .frame(maxHeight: 280)
    }
}
