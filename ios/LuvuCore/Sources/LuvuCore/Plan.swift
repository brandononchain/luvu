import Foundation

public enum PlanStatus: String, Codable, CaseIterable, Sendable {
    case active
    case completed
    case archived
}

public struct Plan: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let householdID: UUID
    public var title: String
    public var notes: String?
    public var startsAt: Date?
    public var endsAt: Date?
    public var locationName: String?
    public var status: PlanStatus
    public var preparationMinutes: Int
    public var travelMinutes: Int
    public var targetArrivalAt: Date?
    public var calendarEventID: String?
    public var createdBy: UUID?
    public var createdAt: Date
    public var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case title, notes
        case startsAt = "starts_at"
        case endsAt = "ends_at"
        case locationName = "location_name"
        case status
        case preparationMinutes = "preparation_minutes"
        case travelMinutes = "travel_minutes"
        case targetArrivalAt = "target_arrival_at"
        case calendarEventID = "calendar_event_id"
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: UUID = UUID(),
        householdID: UUID,
        title: String,
        notes: String? = nil,
        startsAt: Date? = nil,
        endsAt: Date? = nil,
        locationName: String? = nil,
        status: PlanStatus = .active,
        preparationMinutes: Int = 0,
        travelMinutes: Int = 0,
        targetArrivalAt: Date? = nil,
        calendarEventID: String? = nil,
        createdBy: UUID?,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.householdID = householdID
        self.title = title
        self.notes = notes
        self.startsAt = startsAt
        self.endsAt = endsAt
        self.locationName = locationName
        self.status = status
        self.preparationMinutes = max(0, preparationMinutes)
        self.travelMinutes = max(0, travelMinutes)
        self.targetArrivalAt = targetArrivalAt
        self.calendarEventID = calendarEventID
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct PlanItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let planID: UUID
    public var title: String
    public var isCompleted: Bool
    public var dueAt: Date?
    public var assignee: Assignee
    public var sortOrder: Int

    public init(
        id: UUID = UUID(),
        planID: UUID,
        title: String,
        isCompleted: Bool = false,
        dueAt: Date? = nil,
        assignee: Assignee = .unassigned,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.planID = planID
        self.title = title
        self.isCompleted = isCompleted
        self.dueAt = dueAt
        self.assignee = assignee
        self.sortOrder = sortOrder
    }
}

public struct TimeIntelligence: Codable, Equatable, Sendable {
    public var eventStart: Date
    public var targetArrival: Date
    public var preparationMinutes: Int
    public var travelMinutes: Int

    public init(
        eventStart: Date,
        targetArrival: Date? = nil,
        preparationMinutes: Int = 0,
        travelMinutes: Int = 0
    ) {
        self.eventStart = eventStart
        self.targetArrival = targetArrival ?? eventStart
        self.preparationMinutes = max(0, preparationMinutes)
        self.travelMinutes = max(0, travelMinutes)
    }

    public var leaveBy: Date {
        targetArrival.addingTimeInterval(TimeInterval(-travelMinutes * 60))
    }

    public var startGettingReadyBy: Date {
        leaveBy.addingTimeInterval(TimeInterval(-preparationMinutes * 60))
    }
}
