import SwiftUI
import LuvuCore

struct MemoriesView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var memories: [SharedMemory] = []
    @State private var candidates: [MemoryCandidate] = []
    @State private var editingMemory: SharedMemory?
    @State private var showingNewMemory = false
    @State private var resolvingCandidateID: UUID?
    @State private var loading = false

    private let repository = SharedLifeRepository()
    private let memoryEngine = MemoryEngineService()

    var body: some View {
        NavigationStack {
            LuvuPage {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        LuvuSectionHeader(
                            title: "Memories",
                            detail: "Only the things you choose to let luvu remember."
                        )

                        Spacer()

                        Button {
                            showingNewMemory = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(LuvuTheme.cocoa)
                                .frame(width: 44, height: 44)
                                .background(LuvuTheme.oat.opacity(0.58))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.luvuPress)
                        .accessibilityLabel("Add memory")
                    }
                    .padding(.top, 18)

                    if !candidates.isEmpty {
                        candidateSection
                    }

                    rememberedSection
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task { await load() }
            .refreshable { await load() }
            .onChange(of: session.sharedLifeRevision) { _, _ in
                Task { await load() }
            }
            .sheet(item: $editingMemory) { memory in
                MemoryEditor(memory: memory) {
                    await load()
                }
                .environmentObject(session)
            }
            .sheet(isPresented: $showingNewMemory) {
                MemoryEditor(memory: nil) {
                    await load()
                }
                .environmentObject(session)
            }
        }
    }

    private var candidateSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            LuvuSectionHeader(
                title: "luvu noticed",
                detail: "Nothing becomes memory until you approve it."
            )

            ForEach(candidates) { candidate in
                candidateCard(candidate)
            }
        }
    }

    private var rememberedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            LuvuSectionHeader(
                title: "Remembered",
                detail: memories.isEmpty ? nil : "\(memories.count) approved"
            )

            if loading && memories.isEmpty {
                ProgressView()
                    .tint(LuvuTheme.cocoa)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 28)
            } else if memories.isEmpty {
                LuvuEmptyState(
                    icon: "sparkles",
                    title: "Memory grows with you.",
                    message: "Save preferences, routines, places, decisions, or anything that helps luvu understand the two of you."
                )
            } else {
                ForEach(memories) { memory in
                    Button {
                        editingMemory = memory
                    } label: {
                        memoryCard(memory)
                    }
                    .buttonStyle(.luvuPress)
                    .contextMenu {
                        Button("Edit") {
                            editingMemory = memory
                        }

                        Button("Delete", role: .destructive) {
                            Task { await delete(memory) }
                        }
                    }
                }
            }
        }
    }

    private func memoryCard(_ memory: SharedMemory) -> some View {
        LuvuCard(padding: 16) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline) {
                    Text(memory.key)
                        .font(.system(size: 16.5, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    Text(memory.kind.rawValue.capitalized)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(LuvuTheme.mauve)
                }

                Text(memory.value)
                    .font(.system(size: 14.5))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .multilineTextAlignment(.leading)

                if let source = memory.sourceLabel, !source.isEmpty {
                    Label(source, systemImage: "info.circle")
                        .font(.system(size: 11.5))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }

                if memory.visibility == .privateToCreator {
                    Label("Private to you", systemImage: "lock")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }
            }
        }
    }

    private func candidateCard(_ candidate: MemoryCandidate) -> some View {
        LuvuCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Label(
                        candidate.kind.rawValue.capitalized,
                        systemImage: "sparkles"
                    )
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(LuvuTheme.mauve)

                    Spacer()

                    Text("\(Int(candidate.confidence * 100))% confident")
                        .font(.system(size: 11))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }

                Text(candidate.key)
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text(candidate.value)
                    .font(.system(size: 14.5))
                    .foregroundStyle(LuvuTheme.cocoa)

                if let reason = candidate.sourceLabel, !reason.isEmpty {
                    Text("Why luvu noticed this: \(reason)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }

                HStack(spacing: 10) {
                    Button("Not now") {
                        Task { await resolve(candidate, accept: false) }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(LuvuTheme.oat.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .disabled(resolvingCandidateID != nil)

                    Button {
                        Task { await resolve(candidate, accept: true) }
                    } label: {
                        Group {
                            if resolvingCandidateID == candidate.id {
                                ProgressView().tint(.white)
                            } else {
                                Text("Remember")
                            }
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(LuvuTheme.cocoa)
                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }
                    .buttonStyle(.luvuPress)
                    .disabled(resolvingCandidateID != nil)
                }
            }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        loading = true
        defer { loading = false }

        do {
            async let loadedMemories = repository.memories(householdID: householdID)
            async let loadedCandidates = memoryEngine.pendingCandidates(householdID: householdID)

            memories = try await loadedMemories
            candidates = try await loadedCandidates
        } catch {
            session.errorMessage = "Couldn’t load everything luvu remembers. \(error.localizedDescription)"
        }
    }

    private func resolve(_ candidate: MemoryCandidate, accept: Bool) async {
        resolvingCandidateID = candidate.id
        defer { resolvingCandidateID = nil }

        do {
            try await memoryEngine.resolve(
                candidateID: candidate.id,
                accept: accept
            )
            await load()
        } catch {
            session.errorMessage = "Couldn’t update that memory. \(error.localizedDescription)"
        }
    }

    private func delete(_ memory: SharedMemory) async {
        do {
            try await repository.deleteMemory(id: memory.id)
            await load()
        } catch {
            session.errorMessage = "Couldn’t delete that memory. \(error.localizedDescription)"
        }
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
    @State private var saving = false

    private let repository = SharedLifeRepository()

    init(
        memory: SharedMemory?,
        onSaved: @escaping () async -> Void
    ) {
        self.memory = memory
        self.onSaved = onSaved
        _key = State(initialValue: memory?.key ?? "")
        _value = State(initialValue: memory?.value ?? "")
        _visibility = State(initialValue: memory?.visibility ?? .shared)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What should luvu remember?", text: $key)

                    TextField("Add the detail", text: $value, axis: .vertical)
                        .lineLimit(2...6)
                }

                Section("Who can see this?") {
                    Picker("Visibility", selection: $visibility) {
                        Text("Shared with us")
                            .tag(MemoryVisibility.shared)

                        Text("Private to me")
                            .tag(MemoryVisibility.privateToCreator)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                if let source = memory?.sourceLabel {
                    Section("Why luvu knows this") {
                        Text(source)
                            .font(.system(size: 13))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle(memory == nil ? "New memory" : "Edit memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        if saving {
                            ProgressView()
                        } else {
                            Text("Save")
                        }
                    }
                    .disabled(!formIsValid || saving)
                }
            }
        }
    }

    private var formIsValid: Bool {
        !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func save() async {
        guard formIsValid else { return }
        saving = true
        defer { saving = false }

        do {
            if let memory {
                try await repository.updateMemory(
                    id: memory.id,
                    key: key.trimmingCharacters(in: .whitespacesAndNewlines),
                    value: value.trimmingCharacters(in: .whitespacesAndNewlines),
                    visibility: visibility
                )
            } else if
                let householdID = session.householdID,
                let userID = SupabaseProvider.client.auth.currentUser?.id {
                try await repository.createMemory(
                    SharedMemory(
                        householdID: householdID,
                        kind: .fact,
                        key: key.trimmingCharacters(in: .whitespacesAndNewlines),
                        value: value.trimmingCharacters(in: .whitespacesAndNewlines),
                        visibility: visibility,
                        sourceLabel: "Added by you",
                        createdBy: userID
                    )
                )
            }

            await onSaved()
            dismiss()
        } catch {
            session.errorMessage = "Couldn’t save that memory. \(error.localizedDescription)"
        }
    }
}
