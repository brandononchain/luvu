import SwiftUI
import LuvuCore

struct ProposalReviewSheet: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            LuvuPage {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Before luvu saves this…")
                            .font(.system(size: 29, weight: .medium, design: .serif))
                            .foregroundStyle(LuvuTheme.cocoa)

                        Text("Check what luvu understood. Nothing is added until you confirm.")
                            .font(.system(size: 14))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }
                    .padding(.top, 14)

                    ForEach(session.proposals) { proposal in
                        proposalCard(proposal)
                    }

                    Button("Not quite — go back") {
                        session.proposals = []
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        session.proposals = []
                        dismiss()
                    }
                }
            }
        }
    }

    private func proposalCard(_ proposal: SharedItemProposal) -> some View {
        LuvuCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(kindLabel(proposal.kind.value), systemImage: kindIcon(proposal.kind.value))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(LuvuTheme.mauve)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(LuvuTheme.dustyRose.opacity(0.16))
                        .clipShape(Capsule())

                    Spacer()

                    if proposal.needsConfirmation {
                        Label("Check details", systemImage: "exclamationmark.circle")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(LuvuTheme.mauve)
                    }
                }

                Text(proposal.title.value ?? "Untitled")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                VStack(alignment: .leading, spacing: 7) {
                    if let starts = proposal.startsAt.value {
                        Label(
                            starts.formatted(date: .abbreviated, time: .shortened),
                            systemImage: "calendar"
                        )
                    }

                    if let due = proposal.dueAt.value {
                        Label(
                            "Due " + due.formatted(date: .abbreviated, time: .shortened),
                            systemImage: "clock"
                        )
                    }

                    if let place = proposal.locationName.value, !place.isEmpty {
                        Label(place, systemImage: "mappin")
                    }

                    if let assignee = proposal.assignee.value {
                        Label(assigneeLabel(assignee), systemImage: "person.2")
                    }
                }
                .font(.system(size: 13))
                .foregroundStyle(LuvuTheme.textSecondary)

                Button {
                    Task {
                        await session.confirm(proposal)
                        if session.proposals.isEmpty {
                            dismiss()
                        }
                    }
                } label: {
                    LuvuPrimaryButtonLabel(
                        title: "Add to us",
                        icon: "heart"
                    )
                }
                .buttonStyle(.plain)
                .disabled(session.isWorking)
            }
        }
    }

    private func kindLabel(_ kind: SharedItemKind?) -> String {
        switch kind {
        case .doTask: return "Task"
        case .beThere: return "Time"
        case .plan: return "Plan"
        case .remember: return "Memory"
        case .ask: return "Question"
        case nil: return "Item"
        }
    }

    private func kindIcon(_ kind: SharedItemKind?) -> String {
        switch kind {
        case .doTask: return "checkmark"
        case .beThere: return "clock"
        case .plan: return "calendar"
        case .remember: return "sparkles"
        case .ask: return "questionmark"
        case nil: return "heart"
        }
    }

    private func assigneeLabel(_ assignee: SharedItemAssignee) -> String {
        switch assignee {
        case .me: return "For me"
        case .partner: return "For my person"
        case .together: return "For us"
        case .unassigned: return "Unassigned"
        }
    }
}
