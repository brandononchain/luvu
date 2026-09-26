import Foundation

public struct LuvuAgentAction: Codable, Equatable, Sendable {
    public let kind: SharedItemKind
    public let title: String
    public let assignee: Assignee
    public let dueAt: Date?
    public let startsAt: Date?
    public let locationName: String?
    public let confidence: Double
    public let reason: String

    public init(
        kind: SharedItemKind,
        title: String,
        assignee: Assignee,
        dueAt: Date? = nil,
        startsAt: Date? = nil,
        locationName: String? = nil,
        confidence: Double,
        reason: String
    ) {
        self.kind = kind
        self.title = title
        self.assignee = assignee
        self.dueAt = dueAt
        self.startsAt = startsAt
        self.locationName = locationName
        self.confidence = confidence
        self.reason = reason
    }
}

public struct LuvuAgentTurn: Codable, Equatable, Sendable {
    public let threadID: UUID
    public let reply: String
    public let clarificationQuestion: String?
    public let proposedActions: [LuvuAgentAction]
    public let memoryDocumentIDs: [UUID]

    public init(
        threadID: UUID,
        reply: String,
        clarificationQuestion: String? = nil,
        proposedActions: [LuvuAgentAction] = [],
        memoryDocumentIDs: [UUID] = []
    ) {
        self.threadID = threadID
        self.reply = reply
        self.clarificationQuestion = clarificationQuestion
        self.proposedActions = proposedActions
        self.memoryDocumentIDs = memoryDocumentIDs
    }
}
