import SwiftUI
import UIKit
import LuvuCore

struct MessagesRootView: View {
    @StateObject private var model: MessagesModel
    @FocusState private var inputFocused: Bool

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
        VStack(alignment: .leading, spacing: 16) {
            header

            Group {
                switch model.state {
                case .signedOut:
                    signedOut
                case .ready:
                    capture
                case .loading:
                    loading
                case .review(let proposals):
                    review(proposals)
                case .agent(let turn):
                    agentResult(turn)
                case .error(let message):
                    errorState(message)
                }
            }
            .transition(MessagesMotion.swap)
            .id(stateKey)

            Spacer(minLength: 0)
        }
        .animation(MessagesMotion.standard, value: stateKey)
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(MessagesTheme.cocoa)
        .tint(MessagesTheme.cocoa)
        .background(MessagesTheme.ivory.ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .task {
            model.reloadSession()
            if case .ready = model.state { inputFocused = true }
        }
    }

    /// Identity for state-change transitions.
    private var stateKey: String {
        switch model.state {
        case .signedOut: "signedOut"
        case .ready: "ready"
        case .loading: "loading"
        case .review: "review"
        case .agent: "agent"
        case .error: "error"
        }
    }

    private var trimmedText: String {
        model.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Image("BrandWordmark")
                .resizable()
                .scaledToFit()
                .frame(height: 26)
                .accessibilityLabel("luvu")

            Spacer()

            Text("for the two of you")
                .font(.system(size: 12))
                .foregroundStyle(MessagesTheme.secondary)
        }
    }

    // MARK: - Signed out

    private var signedOut: some View {
        VStack(spacing: 16) {
            Image("BrandMark")
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text("Connect luvu")
                    .font(.system(size: 24, weight: .medium, design: .serif))

                Text("Sign in and pair with your person in the luvu app. Then you can add plans right here in your chat.")
                    .font(.system(size: 15))
                    .foregroundStyle(MessagesTheme.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: onOpenApp) {
                MessagesPrimaryLabel(title: "Open luvu", icon: "arrow.up.right")
            }
            .buttonStyle(.luvuPress)

            Button {
                model.reloadSession()
            } label: {
                MessagesSecondaryLabel(title: "I’ve signed in — check again")
            }
            .buttonStyle(.luvuPress)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
    }

    // MARK: - Capture

    private var capture: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(model.editingItemID == nil ? "What should we add?" : "Make a quick change")
                .font(.system(size: 24, weight: .medium, design: .serif))

            HStack(alignment: .bottom, spacing: 10) {
                TextField(
                    model.editingItemID == nil
                        ? "Soccer Saturday at 10, pick up Ava at 4…"
                        : "Update the title…",
                    text: $model.text,
                    axis: .vertical
                )
                .font(.system(size: 16))
                .lineLimit(1...4)
                .focused($inputFocused)
                .submitLabel(.send)
                .onSubmit(submit)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(
                            inputFocused ? MessagesTheme.rose : MessagesTheme.oat.opacity(0.9),
                            lineWidth: inputFocused ? 1.5 : 1
                        )
                }
                .animation(MessagesMotion.quick, value: inputFocused)

                Button(action: submit) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(
                            trimmedText.isEmpty ? MessagesTheme.oat : MessagesTheme.cocoa,
                            in: Circle()
                        )
                        .animation(MessagesMotion.quick, value: trimmedText.isEmpty)
                }
                .buttonStyle(.luvuPress)
                .disabled(trimmedText.isEmpty)
                .accessibilityLabel("Send to luvu")
            }

            if model.editingItemID == nil {
                HStack(spacing: 10) {
                    PasteButton(payloadType: String.self) { strings in
                        let pasted = strings.joined(separator: "\n")
                        Task { @MainActor in
                            model.text = trimmedText.isEmpty ? pasted : model.text + "\n" + pasted
                        }
                    }
                    .buttonBorderShape(.capsule)
                    .labelStyle(.titleAndIcon)
                    .controlSize(.small)
                    .tint(MessagesTheme.cocoa)

                    Text("Paste a message from the chat")
                        .font(.system(size: 12))
                        .foregroundStyle(MessagesTheme.secondary)
                }
            }

            Text(
                model.editingItemID == nil
                    ? "Say it naturally. luvu works out whether it’s a plan, a task, or a question — nothing is saved until you confirm."
                    : "This updates the existing luvu card — it won’t create a duplicate."
            )
            .font(.system(size: 12))
            .foregroundStyle(MessagesTheme.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func submit() {
        guard !trimmedText.isEmpty else { return }
        inputFocused = false
        Task {
            let savedEdit = await model.submit()
            if savedEdit {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                onEditSaved()
            }
        }
    }

    // MARK: - Loading

    private var loading: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
                .tint(MessagesTheme.rose)

            Text("Reading that…")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(MessagesTheme.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 160)
    }

    // MARK: - Review

    private func review(_ proposals: [SharedItemProposal]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(proposals.isEmpty ? "luvu didn’t find anything to add" : "Does this look right?")
                    .font(.system(size: 22, weight: .medium, design: .serif))

                ForEach(proposals) { proposal in
                    MessagesCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                MessagesKindChip(title: proposal.kind.value?.rawValue ?? "item")
                                Spacer()
                                if proposal.needsConfirmation {
                                    Label("Check details", systemImage: "exclamationmark.circle")
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(MessagesTheme.mauve)
                                }
                            }

                            Text(proposal.title.value ?? "Untitled")
                                .font(.system(size: 17, weight: .semibold))
                                .fixedSize(horizontal: false, vertical: true)

                            if let startsAt = proposal.startsAt.value ?? proposal.dueAt.value {
                                Label(
                                    startsAt.formatted(
                                        .dateTime.weekday(.wide).month(.abbreviated).day().hour().minute()
                                    ),
                                    systemImage: "calendar"
                                )
                                .font(.system(size: 13))
                                .foregroundStyle(MessagesTheme.secondary)
                            }

                            if let place = proposal.locationName.value, !place.isEmpty {
                                Label(place, systemImage: "mappin.and.ellipse")
                                    .font(.system(size: 13))
                                    .foregroundStyle(MessagesTheme.secondary)
                            }

                            Button {
                                Task {
                                    if let item = await model.confirm(proposal) {
                                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                                        onSendCard(item.id, item.title)
                                    }
                                }
                            } label: {
                                MessagesPrimaryLabel(title: "Add to us", icon: "heart.fill")
                            }
                            .buttonStyle(.luvuPress)
                        }
                    }
                }

                Button { model.reset() } label: {
                    MessagesSecondaryLabel(title: proposals.isEmpty ? "Try different words" : "Change it")
                }
                .buttonStyle(.luvuPress)
            }
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Agent

    private func agentResult(_ turn: LuvuAgentTurn) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                MessagesCard {
                    Text(turn.reply)
                        .font(.system(size: 16))
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let clarification = turn.clarificationQuestion, !clarification.isEmpty {
                    Text(clarification)
                        .font(.system(size: 19, weight: .medium, design: .serif))
                }

                ForEach(Array(turn.proposedActions.enumerated()), id: \.offset) { _, action in
                    MessagesCard {
                        VStack(alignment: .leading, spacing: 10) {
                            MessagesKindChip(title: action.kind.rawValue)

                            Text(action.title)
                                .font(.system(size: 17, weight: .semibold))

                            if !action.reason.isEmpty {
                                Text(action.reason)
                                    .font(.system(size: 13))
                                    .foregroundStyle(MessagesTheme.secondary)
                            }

                            Button {
                                Task {
                                    if let item = await model.confirm(action) {
                                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                                        onSendCard(item.id, item.title)
                                    }
                                }
                            } label: {
                                MessagesPrimaryLabel(title: "Add to us", icon: "heart.fill")
                            }
                            .buttonStyle(.luvuPress)
                        }
                    }
                }

                Button { model.reset() } label: {
                    MessagesSecondaryLabel(title: "Ask something else")
                }
                .buttonStyle(.luvuPress)
            }
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Error

    private func errorState(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("That didn’t go through", systemImage: "exclamationmark.bubble")
                .font(.system(size: 18, weight: .semibold))

            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(MessagesTheme.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button { model.reloadSession() } label: {
                MessagesPrimaryLabel(title: "Try again", icon: "arrow.clockwise")
            }
            .buttonStyle(.luvuPress)
        }
    }
}
