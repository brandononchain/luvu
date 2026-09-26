import Foundation

public struct MemoryCandidate: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let householdID: UUID
    public let proposedForUserID: UUID?
    public let kind: MemoryKind
    public let key: String
    public let value: String
    public let visibility: MemoryVisibility
    public let sourceLabel: String?
    public let sourceType: String?
    public let sourceID: UUID?
    public let confidence: Double
    public let importance: Double
    public let status: String
    public let createdAt: Date
    public let resolvedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case proposedForUserID = "proposed_for_user_id"
        case kind
        case key
        case value
        case visibility
        case sourceLabel = "source_label"
        case sourceType = "source_type"
        case sourceID = "source_id"
        case confidence
        case importance
        case status
        case createdAt = "created_at"
        case resolvedAt = "resolved_at"
    }
}
