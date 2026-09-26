import SwiftUI
import LuvuCore

struct SuggestionsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var suggestions: [LuvuSuggestion] = []
    @State private var loading = false
    @State private var errorMessage: String?

    private let service = SuggestionService()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("A gentler next step")
                    .font(.system(size: 32, weight: .medium, design: .serif))

                Text("luvu can surface useful open loops, timing, and planning ideas. Nothing happens unless you choose it.")
                    .foregroundStyle(LuvuTheme.textSecondary)

                if loading {
                    ProgressView("Looking at what you two already shared…")
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else if suggestions.isEmpty {
                    Text("Nothing needs your attention right now.")
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(LuvuTheme.sage.opacity(0.22))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                } else {
                    ForEach(suggestions) { suggestion in
                        suggestionCard(suggestion)
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(LuvuTheme.mauve)
                }
            }
            .padding(20)
        }
        .background(LuvuTheme.ivory)
        .navigationTitle("Next")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await load() }
    }

    private func suggestionCard(_ suggestion: LuvuSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(suggestion.title)
                .font(.headline)

            Text(suggestion.reason)
                .font(.subheadline)
                .foregroundStyle(LuvuTheme.textSecondary)

            if let action = suggestion.proposedAction {
                Text(action)
                    .font(.subheadline.weight(.medium))
            }

            HStack {
                Button("Not now") {
                    Task { await respond(to: suggestion, accepted: false) }
                }
                .buttonStyle(.bordered)

                Button("Use this") {
                    Task { await respond(to: suggestion, accepted: true) }
                }
                .buttonStyle(.borderedProminent)
                .tint(LuvuTheme.cocoa)
            }
        }
        .padding(16)
        .background(.white.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        loading = true
        defer { loading = false }

        do {
            suggestions = try await service.load(householdID: householdID)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func respond(to suggestion: LuvuSuggestion, accepted: Bool) async {
        guard let householdID = session.householdID else { return }

        let fingerprint = "\(suggestion.kind.rawValue):\(suggestion.title):\(suggestion.reason)"
        try? await service.feedback(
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
    }
}
