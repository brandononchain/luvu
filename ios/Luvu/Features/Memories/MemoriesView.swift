import SwiftUI
import LuvuCore

struct MemoriesView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var memories: [SharedMemory] = []
    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            List(memories) { memory in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(memory.key).font(.headline)
                        Spacer()
                        Text(memory.kind.rawValue.capitalized)
                            .font(.caption)
                            .foregroundStyle(LuvuTheme.mauve)
                    }
                    Text(memory.value)
                    if let source = memory.sourceLabel {
                        Text("Why luvu knows this: \(source)")
                            .font(.caption2)
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }
                }
                .padding(.vertical, 4)
            }
            .overlay {
                if memories.isEmpty {
                    ContentUnavailableView(
                        "Shared memory grows with you",
                        systemImage: "sparkles",
                        description: Text("Approved preferences, routines, places, and decisions can live here.")
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle("Memories")
            .task { await load() }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        memories = (try? await repository.memories(householdID: householdID)) ?? []
    }
}
