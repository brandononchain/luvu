import Foundation
import LuvuCore

struct SharedItemRecord: Codable, Sendable {
    let id: UUID
    let householdID: UUID
    let kind: SharedItemKind
    let title: String
    let notes: String?
    let status: SharedItemStatus
    let assigneeType: DatabaseAssigneeType
    let assigneeUserID: UUID?
    let dueAt: Date?
    let startsAt: Date?
    let locationName: String?
    let createdBy: UUID?
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case kind
        case title
        case notes
        case status
        case assigneeType = "assignee_type"
        case assigneeUserID = "assignee_user_id"
        case dueAt = "due_at"
        case startsAt = "starts_at"
        case locationName = "location_name"
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    enum DatabaseAssigneeType: String, Codable, Sendable {
        case member
        case together
        case unassigned
    }

    func domain(currentUserID: UUID) -> SharedItem {
        let assignee: Assignee
        switch assigneeType {
        case .together:
            assignee = .together
        case .unassigned:
            assignee = .unassigned
        case .member:
            assignee = assigneeUserID == currentUserID ? .me : .partner
        }

        return SharedItem(
            id: id,
            householdID: householdID,
            kind: kind,
            title: title,
            notes: notes,
            assignee: assignee,
            dueAt: dueAt,
            startsAt: startsAt,
            locationName: locationName,
            status: status,
            createdBy: createdBy,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}

struct SharedItemWriteRecord: Encodable, Sendable {
    let householdID: UUID
    let kind: SharedItemKind
    let title: String
    let notes: String?
    let status: SharedItemStatus
    let assigneeType: SharedItemRecord.DatabaseAssigneeType
    let assigneeUserID: UUID?
    let dueAt: Date?
    let startsAt: Date?
    let locationName: String?
    let createdBy: UUID?

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case kind
        case title
        case notes
        case status
        case assigneeType = "assignee_type"
        case assigneeUserID = "assignee_user_id"
        case dueAt = "due_at"
        case startsAt = "starts_at"
        case locationName = "location_name"
        case createdBy = "created_by"
    }

    init(item: SharedItem, currentUserID: UUID, partnerUserID: UUID?) {
        householdID = item.householdID
        kind = item.kind
        title = item.title
        notes = item.notes
        status = item.status
        dueAt = item.dueAt
        startsAt = item.startsAt
        locationName = item.locationName
        createdBy = item.createdBy

        switch item.assignee {
        case .me:
            assigneeType = .member
            assigneeUserID = currentUserID
        case .partner:
            if let partnerUserID {
                assigneeType = .member
                assigneeUserID = partnerUserID
            } else {
                assigneeType = .unassigned
                assigneeUserID = nil
            }
        case .together:
            assigneeType = .together
            assigneeUserID = nil
        case .unassigned:
            assigneeType = .unassigned
            assigneeUserID = nil
        }
    }
}
