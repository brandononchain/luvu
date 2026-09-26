import Foundation

public enum SuggestionKind: String, Codable, Sendable {
    case leaveSoon
    case openLoop
    case planTemplate
    case weeklyPreview
    case littleMoment
    case clarification
}

public struct LuvuSuggestion: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let householdID: UUID
    public var kind: SuggestionKind
    public var title: String
    public var reason: String
    public var proposedAction: String?
    public var createdAt: Date
    public var expiresAt: Date?
    public var memoryDocumentIDs: [UUID]

    public init(
        id: UUID = UUID(),
        householdID: UUID,
        kind: SuggestionKind,
        title: String,
        reason: String,
        proposedAction: String? = nil,
        createdAt: Date = .now,
        expiresAt: Date? = nil,
        memoryDocumentIDs: [UUID] = []
    ) {
        self.id = id
        self.householdID = householdID
        self.kind = kind
        self.title = title
        self.reason = reason
        self.proposedAction = proposedAction
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.memoryDocumentIDs = memoryDocumentIDs
    }
}
