import Foundation

struct PendingMutation: Codable, Identifiable, Sendable {
    enum Operation: String, Codable, Sendable {
        case completeSharedItem
        case createMoment
        case createMemory
    }

    let id: UUID
    let operation: Operation
    let resourceID: UUID?
    let payload: Data
    let createdAt: Date
    var attempts: Int

    init(
        id: UUID = UUID(),
        operation: Operation,
        resourceID: UUID? = nil,
        payload: Data,
        createdAt: Date = .now,
        attempts: Int = 0
    ) {
        self.id = id
        self.operation = operation
        self.resourceID = resourceID
        self.payload = payload
        self.createdAt = createdAt
        self.attempts = attempts
    }
}

actor OfflineMutationQueue {
    static let shared = OfflineMutationQueue()
    private var mutations: [PendingMutation] = []

    init() {
        mutations = (try? Self.load()) ?? []
    }

    func enqueue(_ mutation: PendingMutation) throws {
        guard !mutations.contains(where: { $0.id == mutation.id }) else { return }
        mutations.append(mutation)
        try persist()
    }

    func all() -> [PendingMutation] {
        mutations.sorted { $0.createdAt < $1.createdAt }
    }

    func acknowledge(_ id: UUID) throws {
        mutations.removeAll { $0.id == id }
        try persist()
    }

    func recordFailure(_ id: UUID) throws {
        guard let index = mutations.firstIndex(where: { $0.id == id }) else { return }
        mutations[index].attempts += 1
        try persist()
    }

    private func persist() throws {
        let data = try JSONEncoder().encode(mutations)
        try data.write(to: Self.url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private static func load() throws -> [PendingMutation] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try JSONDecoder().decode([PendingMutation].self, from: Data(contentsOf: url))
    }

    private static var url: URL {
        let directory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory.appendingPathComponent("luvu-offline-mutations.json")
    }
}
