import SwiftUI
import UIKit
import LuvuCore

private struct AgentChatMessage: Identifiable {
    enum Role {
        case user
        case luvu
    }

    let id = UUID()
    let role: Role
    let text: String
}

struct AgentView: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var messages: [AgentChatMessage] = [
        AgentChatMessage(
            role: .luvu,
            text: "What can I help the two of you figure out?"
        )
    ]
    @State private var draft = ""
    @State private var latestTurn: LuvuAgentTurn?
    @State private var threadID: UUID?
    @State private var isSending = false
    @State private var errorMessage: String?

    private let agent = LuvuAgentService()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            intro

                            ForEach(messages) { message in
                                messageBubble(message)
                                    .id(message.id)
                            }

                            if let turn = latestTurn {
                                actionSection(turn)
                            }

                            if isSending {
                                thinking
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 12)
                        .padding(.bottom, 20)
                    }
                    .onChange(of: messages.count) { _, _ in
                        if let last = messages.last {
                            withAnimation {
                                proxy.scrollTo(
                                    last.id,
                                    anchor: .bottom
                                )
                            }
                        }
                    }
                }

                composer
            }
            .background(LuvuTheme.ivory)
            .navigationTitle("luvu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert(
                "luvu couldn't answer",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var intro: some View {
        VStack(spacing: 5) {
            Image("BrandWordmark")
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 28)
                .accessibilityLabel("luvu")

            Text("less managing. more us.")
                .font(.system(size: 13))
                .foregroundStyle(LuvuTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }

    private func messageBubble(
        _ message: AgentChatMessage
    ) -> some View {
        HStack {
            if message.role == .luvu {
                VStack(alignment: .leading, spacing: 5) {
                    Text("luvu")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LuvuTheme.mauve)

                    Text(message.text)
                        .font(.system(size: 16))
                        .foregroundStyle(LuvuTheme.cocoa)
                }
                .padding(14)
                .background(.white.opacity(0.9))
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous
                    )
                )

                Spacer(minLength: 48)
            } else {
                Spacer(minLength: 48)

                Text(message.text)
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(LuvuTheme.cocoa)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous
                        )
                    )
            }
        }
    }

    @ViewBuilder
    private func actionSection(
        _ turn: LuvuAgentTurn
    ) -> some View {
        if !turn.proposedActions.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Ready to add")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LuvuTheme.textSecondary)

                ForEach(
                    Array(turn.proposedActions.enumerated()),
                    id: \.offset
                ) { _, action in
                    actionCard(action)
                }
            }
            .padding(.top, 4)
        }
    }

    private func actionCard(
        _ action: LuvuAgentAction
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(action.kind.rawValue.capitalized)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LuvuTheme.mauve)

                Spacer()

                Text("\(Int(action.confidence * 100))%")
                    .font(.caption2)
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            Text(action.title)
                .font(.headline)
                .foregroundStyle(LuvuTheme.cocoa)

            if !action.reason.isEmpty {
                Text(action.reason)
                    .font(.caption)
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            HStack {
                if let startsAt = action.startsAt ?? action.dueAt {
                    Label(
                        startsAt.formatted(
                            date: .abbreviated,
                            time: .shortened
                        ),
                        systemImage: "clock"
                    )
                }

                if let location = action.locationName {
                    Label(location, systemImage: "mappin")
                }
            }
            .font(.caption)
            .foregroundStyle(LuvuTheme.textSecondary)

            Button {
                Task { await add(action) }
            } label: {
                Label("Add to us", systemImage: "heart")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(LuvuTheme.cocoa)
        }
        .padding(14)
        .background(LuvuTheme.oat.opacity(0.38))
        .clipShape(
            RoundedRectangle(
                cornerRadius: 18,
                style: .continuous
            )
        )
    }

    private var thinking: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)

            Text("Looking at your shared context…")
                .font(.caption)
                .foregroundStyle(LuvuTheme.textSecondary)

            Spacer()
        }
        .padding(12)
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField(
                "Ask about plans, timing, memories…",
                text: $draft,
                axis: .vertical
            )
            .lineLimit(1...4)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(.white)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
            )

            Button {
                Task { await send() }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 48, height: 48)
                    .foregroundStyle(.white)
                    .background(LuvuTheme.dustyRose)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                    )
            }
            .disabled(
                isSending
                || draft.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty
            )
        }
        .padding(14)
        .background(.ultraThinMaterial)
    }

    private func send() async {
        guard let householdID = session.householdID else { return }

        let clean = draft.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else { return }

        draft = ""
        latestTurn = nil
        messages.append(
            AgentChatMessage(
                role: .user,
                text: clean
            )
        )

        isSending = true
        defer { isSending = false }

        do {
            let turn = try await agent.send(
                householdID: householdID,
                message: clean,
                threadID: threadID
            )
            threadID = turn.threadID
            latestTurn = turn

            let response = [
                turn.reply,
                turn.clarificationQuestion
            ]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")

            if !response.isEmpty {
                messages.append(
                    AgentChatMessage(
                        role: .luvu,
                        text: response
                    )
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func add(
        _ action: LuvuAgentAction
    ) async {
        let proposal = SharedItemProposal(
            kind: .init(
                value: action.kind,
                confidence: action.confidence
            ),
            title: .init(
                value: action.title,
                confidence: action.confidence
            ),
            assignee: .init(
                value: action.assignee,
                confidence: action.confidence
            ),
            dueAt: .init(
                value: action.dueAt,
                confidence: action.confidence
            ),
            startsAt: .init(
                value: action.startsAt,
                confidence: action.confidence
            ),
            locationName: .init(
                value: action.locationName,
                confidence: action.confidence
            ),
            sourceText: action.reason
        )

        await session.confirm(proposal)

        if session.errorMessage == nil {
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
        }
    }
}
