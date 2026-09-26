import SwiftUI
import LuvuCore

struct MemoriesView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var memories: [SharedMemory] = []
    @State private var candidates: [MemoryCandidate] = []
    @State private var editingMemory: SharedMemory?
    @State private var showingNewMemory = false
    @State private var resolvingCandidateID: UUID?

    private let repository = SharedLifeRepository()
    private let memoryEngine = MemoryEngineService()

    var body: some View {
        NavigationStack {
            List {
                if !candidates.isEmpty {
                    Section {
                        ForEach(candidates) { candidate in
                            candidateCard(candidate)
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("luvu noticed")
                                .textCase(nil)

                            Text("Nothing is remembered until you approve it.")
                                .font(.caption2)
                                .foregroundStyle(LuvuTheme.textSecondary)
                                .textCase(nil)
                        }
                    }
                }

                Section("Remembered") {
                    ForEach(memories) { memory in
                        Button {
                            editingMemory = memory
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(memory.key)
                                        .font(.headline)
                                        .foregroundStyle(LuvuTheme.cocoa)

                                    Spacer()

                                    Text(memory.kind.rawValue.capitalized)
                                        .font(.caption)
                                        .foregroundStyle(LuvuTheme.mauve)
                                }

                                Text(memory.value)
                                    .foregroundStyle(LuvuTheme.cocoa)

                                if let source = memory.sourceLabel {
                                    Text("Why luvu knows this: \(source)")
                                        .font(.caption2)
                                        .foregroundStyle(
                                            LuvuTheme.textSecondary
                                        )
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        Task { await delete(offsets) }
                    }
                }
            }
            .overlay {
                if memories.isEmpty && candidates.isEmpty {
                    ContentUnavailableView(
                        "Shared memory grows with you",
                        systemImage: "sparkles",
                        description: Text(
                            "Approved preferences, routines, places, and decisions can live here."
                        )
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle("Memories")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewMemory = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .task { await load() }
            .refreshable { await load() }
            .onChange(of: session.sharedLifeRevision) { _, _ in
                Task { await load() }
            }
            .sheet(item: $editingMemory) { memory in
                MemoryEditor(memory: memory) {
                    await load()
                }
            }
            .sheet(isPresented: $showingNewMemory) {
                MemoryEditor(memory: nil) {
                    await load()
                }
                .environmentObject(session)
            }
        }
    }

    private func candidateCard(
        _ candidate: MemoryCandidate
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label(
                    candidate.kind.rawValue.capitalized,
                    systemImage: "sparkles"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(LuvuTheme.mauve)

                Spacer()

                Text("\(Int(candidate.confidence * 100))%")
                    .font(.caption2)
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            Text(candidate.key)
                .font(.headline)
                .foregroundStyle(LuvuTheme.cocoa)

            Text(candidate.value)
                .font(.subheadline)
                .foregroundStyle(LuvuTheme.cocoa)

            if let reason = candidate.sourceLabel {
                Text("Why luvu noticed this: \(reason)")
                    .font(.caption2)
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            HStack(spacing: 8) {
                Button("Not now") {
                    Task {
                        await resolve(
                            candidate,
                            accept: false
                        )
                    }
                }
                .buttonStyle(.bordered)
                .disabled(resolvingCandidateID == candidate.id)

                Button {
                    Task {
                        await resolve(
                            candidate,
                            accept: true
                        )
                    }
                } label: {
                    if resolvingCandidateID == candidate.id {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Label(
                            "Remember this",
                            systemImage: "heart"
                        )
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(LuvuTheme.cocoa)
                .disabled(resolvingCandidateID != nil)
            }
        }
        .padding(.vertical, 6)
    }

    private func load() async {
        guard let householdID = session.householdID else { return }

        async let loadedMemories =
            try? repository.memories(householdID: householdID)

        async let loadedCandidates =
            try? memoryEngine.pendingCandidates(
                householdID: householdID
            )

        memories = await loadedMemories ?? []
        candidates = await loadedCandidates ?? []
    }

    private func resolve(
        _ candidate: MemoryCandidate,
        accept: Bool
    ) async {
        resolvingCandidateID = candidate.id
        defer { resolvingCandidateID = nil }

        do {
            try await memoryEngine.resolve(
                candidateID: candidate.id,
                accept: accept
            )
            await load()
        } catch {}
    }

    private func delete(_ offsets: IndexSet) async {
        let selected = offsets.map { memories[$0] }

        for memory in selected {
            try? await repository.deleteMemory(id: memory.id)
        }

        await load()
    }
}

private struct MemoryEditor: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    let memory: SharedMemory?
    let onSaved: () async -> Void

    @State private var key: String
    @State private var value: String
    @State private var visibility: MemoryVisibility

    private let repository = SharedLifeRepository()

    init(
        memory: SharedMemory?,
        onSaved: @escaping () async -> Void
    ) {
        self.memory = memory
        self.onSaved = onSaved
        _key = State(initialValue: memory?.key ?? "")
        _value = State(initialValue: memory?.value ?? "")
        _visibility = State(
            initialValue: memory?.visibility ?? .shared
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField(
                    "What should luvu remember?",
                    text: $key
                )

                TextField(
                    "Detail",
                    text: $value,
                    axis: .vertical
                )
                .lineLimit(2...6)

                Picker(
                    "Visibility",
                    selection: $visibility
                ) {
                    Text("Shared")
                        .tag(MemoryVisibility.shared)

                    Text("Private to me")
                        .tag(
                            MemoryVisibility.privateToCreator
                        )
                }

                if let source = memory?.sourceLabel {
                    Text("Why luvu knows this: \(source)")
                        .font(.caption)
                        .foregroundStyle(
                            LuvuTheme.textSecondary
                        )
                }
            }
            .navigationTitle(
                memory == nil
                    ? "Remember"
                    : "Edit memory"
            )
            .toolbar {
                ToolbarItem(
                    placement: .cancellationAction
                ) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(
                    placement: .confirmationAction
                ) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(
                        key.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty
                        || value.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty
                    )
                }
            }
        }
    }

    private func save() async {
        do {
            if let memory {
                try await repository.updateMemory(
                    id: memory.id,
                    key: key,
                    value: value,
                    visibility: visibility
                )
            } else if
                let householdID = session.householdID,
                let userID =
                    SupabaseProvider.client.auth.currentUser?.id {
                try await repository.createMemory(
                    SharedMemory(
                        householdID: householdID,
                        kind: .fact,
                        key: key,
                        value: value,
                        visibility: visibility,
                        sourceLabel: "Added by you",
                        createdBy: userID
                    )
                )
            }

            await onSaved()
            dismiss()
        } catch {}
    }
}
