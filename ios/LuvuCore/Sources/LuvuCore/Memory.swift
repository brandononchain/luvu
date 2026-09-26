import Foundation

public enum MemoryKind: String, Codable, CaseIterable, Sendable {
    case person
    case place
    case preference
    case routine
    case decision
    case fact
}

public enum MemoryVisibility: String, Codable, CaseIterable, Sendable {
    case shared
    case privateToCreator
}

public struct SharedMemory: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let householdID: UUID
    public var kind: MemoryKind
    public var key: String
    public var value: String
    public var visibility: MemoryVisibility
    public var sourceLabel: String?
    public var confidence: Double
    public var createdBy: UUID?
    public var createdAt: Date
    public var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case kind, key, value, visibility
        case sourceLabel = "source_label"
        case confidence
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: UUID = UUID(),
        householdID: UUID,
        kind: MemoryKind,
        key: String,
        value: String,
        visibility: MemoryVisibility = .shared,
        sourceLabel: String? = nil,
        confidence: Double = 1,
        createdBy: UUID?,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.householdID = householdID
        self.kind = kind
        self.key = key
        self.value = value
        self.visibility = visibility
        self.sourceLabel = sourceLabel
        self.confidence = min(max(confidence, 0), 1)
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
