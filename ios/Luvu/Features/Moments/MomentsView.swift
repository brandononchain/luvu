import SwiftUI
import LuvuCore

struct MomentsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var moments: [Moment] = []
    @State private var note = ""
    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Leave a little note…", text: $note)
                        Button("Add") { Task { await addNote() } }
                            .disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("Your shared story") {
                    ForEach(moments) { moment in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(moment.title ?? moment.kind.rawValue.capitalized)
                                .font(.headline)
                            if let body = moment.body { Text(body) }
                            Text(moment.happenedAt.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(LuvuTheme.textSecondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle("Moments")
            .task { await load() }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        moments = (try? await repository.moments(householdID: householdID)) ?? []
    }

    private func addNote() async {
        guard
            let householdID = session.householdID,
            let userID = SupabaseProvider.client.auth.currentUser?.id
        else { return }

        let moment = Moment(
            householdID: householdID,
            kind: .note,
            title: "A little note",
            body: note,
            createdBy: userID
        )
        do {
            try await repository.createMoment(moment)
            note = ""
            await load()
        } catch {}
    }
}
