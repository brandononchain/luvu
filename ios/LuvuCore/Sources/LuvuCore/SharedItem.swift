import Foundation

public enum SharedItemKind: String, Codable, CaseIterable, Sendable {
    case doTask = "do"
    case beThere = "be"
    case plan = "plan"
    case remember = "remember"
    case ask = "ask"
}

public enum Assignee: String, Codable, CaseIterable, Sendable {
    case me
    case partner
    case together
    case unassigned
}

public enum SharedItemStatus: String, Codable, CaseIterable, Sendable {
    case proposed
    case active
    case completed
    case snoozed
    case archived
}

public struct SharedItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let householdID: UUID
    public var kind: SharedItemKind
    public var title: String
    public var notes: String?
    public var assignee: Assignee
    public var dueAt: Date?
    public var startsAt: Date?
    public var locationName: String?
    public var status: SharedItemStatus
    public var createdBy: UUID?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        householdID: UUID,
        kind: SharedItemKind,
        title: String,
        notes: String? = nil,
        assignee: Assignee = .unassigned,
        dueAt: Date? = nil,
        startsAt: Date? = nil,
        locationName: String? = nil,
        status: SharedItemStatus = .active,
        createdBy: UUID?,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.householdID = householdID
        self.kind = kind
        self.title = title
        self.notes = notes
        self.assignee = assignee
        self.dueAt = dueAt
        self.startsAt = startsAt
        self.locationName = locationName
        self.status = status
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
