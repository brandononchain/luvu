import SwiftUI
import LuvuCore

struct SuggestionsView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var suggestions: [LuvuSuggestion] = []
    @State private var loading = false

    private let service = SuggestionService()

    var body: some View {
        LuvuPage {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    LuvuSectionHeader(
                        title: "Suggestions",
                        detail: "Useful next steps from what you two already chose to share."
                    )

                    Spacer()

                    Button {
                        Task { await load() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)
                            .frame(width: 42, height: 42)
                            .background(LuvuTheme.oat.opacity(0.56))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.luvuPress)
                }
                .padding(.top, 14)

                Text("luvu never acts on a suggestion by itself. You decide what becomes part of your shared life.")
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)

                if loading {
                    ProgressView()
                        .tint(LuvuTheme.cocoa)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 36)
                } else if suggestions.isEmpty {
                    LuvuEmptyState(
                        icon: "wand.and.stars",
                        title: "Nothing needs a nudge.",
                        message: "When luvu spots an open loop, timing issue, or helpful next step, it can surface it here."
                    )
                } else {
                    ForEach(suggestions) { suggestion in
                        suggestionCard(suggestion)
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func suggestionCard(_ suggestion: LuvuSuggestion) -> some View {
        LuvuCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text(suggestion.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text(suggestion.reason)
                    .font(.system(size: 13.5))
                    .foregroundStyle(LuvuTheme.textSecondary)

                if let action = suggestion.proposedAction, !action.isEmpty {
                    Text(action)
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(LuvuTheme.cocoa)
                        .padding(.top, 2)
                }

                HStack(spacing: 10) {
                    Button("Not now") {
                        Task { await respond(to: suggestion, accepted: false) }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(LuvuTheme.oat.opacity(0.52))
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))

                    Button("Use this") {
                        Task { await respond(to: suggestion, accepted: true) }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(LuvuTheme.cocoa)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                }
                .buttonStyle(.luvuPress)
            }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        loading = true
        defer { loading = false }

        do {
            suggestions = try await service.load(householdID: householdID)
        } catch {
            session.errorMessage = "Couldn’t load suggestions. \(error.localizedDescription)"
        }
    }

    private func respond(to suggestion: LuvuSuggestion, accepted: Bool) async {
        guard let householdID = session.householdID else { return }

        let fingerprint = "\(suggestion.kind.rawValue):\(suggestion.title):\(suggestion.reason)"

        do {
            try await service.feedback(
                householdID: householdID,
                kind: suggestion.kind,
                fingerprint: fingerprint,
                accepted: accepted,
                memoryDocumentIDs: suggestion.memoryDocumentIDs
            )

            suggestions.removeAll { $0.id == suggestion.id }

            if accepted, let action = suggestion.proposedAction {
                await session.extract(action)
            }
        } catch {
            session.errorMessage = "Couldn’t update that suggestion. \(error.localizedDescription)"
        }
    }
}
