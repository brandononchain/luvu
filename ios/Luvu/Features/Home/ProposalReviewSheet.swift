import SwiftUI
import LuvuCore

struct ProposalReviewSheet: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("luvu understood")
                        .font(.system(size: 30, weight: .medium, design: .serif))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text("Check the details before anything is added to your shared life.")
                        .font(.system(size: 14))
                        .foregroundStyle(LuvuTheme.textSecondary)

                    ForEach(session.proposals) { proposal in
                        proposalCard(proposal)
                    }
                }
                .padding(20)
            }
            .background(LuvuTheme.ivory)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func proposalCard(_ proposal: SharedItemProposal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(proposal.kind.value?.rawValue.capitalized ?? "Item")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(LuvuTheme.dustyRose.opacity(0.22))
                    .clipShape(Capsule())

                Spacer()

                if proposal.needsConfirmation {
                    Label("check details", systemImage: "exclamationmark.circle")
                        .font(.caption)
                        .foregroundStyle(LuvuTheme.mauve)
                }
            }

            Text(proposal.title.value ?? "Untitled")
                .font(.system(size: 18, weight: .semibold))

            VStack(alignment: .leading, spacing: 7) {
                if let starts = proposal.startsAt.value {
                    Label(starts.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                }
                if let due = proposal.dueAt.value {
                    Label("Due " + due.formatted(date: .abbreviated, time: .shortened), systemImage: "clock")
                }
                if let place = proposal.locationName.value {
                    Label(place, systemImage: "mappin")
                }
                if let assignee = proposal.assignee.value {
                    Label(assignee.rawValue.capitalized, systemImage: "person.2")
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
                HStack {
                    Text("Add to us")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 16)
                .frame(height: 48)
                .foregroundStyle(.white)
                .background(LuvuTheme.cocoa)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(16)
        .background(.white.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}
