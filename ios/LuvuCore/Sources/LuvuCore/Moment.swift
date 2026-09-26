import Foundation

public enum MomentKind: String, Codable, CaseIterable, Sendable {
    case note
    case photo
    case milestone
    case recap
}

public struct Moment: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let householdID: UUID
    public var kind: MomentKind
    public var title: String?
    public var body: String?
    public var assetPath: String?
    public var happenedAt: Date
    public var relatedPlanID: UUID?
    public var createdBy: UUID?
    public var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdID = "household_id"
        case kind, title, body
        case assetPath = "asset_path"
        case happenedAt = "happened_at"
        case relatedPlanID = "related_plan_id"
        case createdBy = "created_by"
        case createdAt = "created_at"
    }

    public init(
        id: UUID = UUID(),
        householdID: UUID,
        kind: MomentKind,
        title: String? = nil,
        body: String? = nil,
        assetPath: String? = nil,
        happenedAt: Date = .now,
        relatedPlanID: UUID? = nil,
        createdBy: UUID?,
        createdAt: Date = .now
    ) {
        self.id = id
        self.householdID = householdID
        self.kind = kind
        self.title = title
        self.body = body
        self.assetPath = assetPath
        self.happenedAt = happenedAt
        self.relatedPlanID = relatedPlanID
        self.createdBy = createdBy
        self.createdAt = createdAt
    }
}
