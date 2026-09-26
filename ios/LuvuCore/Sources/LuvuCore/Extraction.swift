import Foundation

public struct ExtractionField<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    public var value: Value?
    public var confidence: Double
    public var requiresConfirmation: Bool

    public init(value: Value?, confidence: Double, requiresConfirmation: Bool = false) {
        self.value = value
        self.confidence = max(0, min(confidence, 1))
        self.requiresConfirmation = requiresConfirmation
    }
}

public struct SharedItemProposal: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var kind: ExtractionField<SharedItemKind>
    public var title: ExtractionField<String>
    public var assignee: ExtractionField<Assignee>
    public var dueAt: ExtractionField<Date>
    public var startsAt: ExtractionField<Date>
    public var locationName: ExtractionField<String>
    public var sourceText: String

    public init(
        id: UUID = UUID(),
        kind: ExtractionField<SharedItemKind>,
        title: ExtractionField<String>,
        assignee: ExtractionField<Assignee> = .init(value: .unassigned, confidence: 1),
        dueAt: ExtractionField<Date> = .init(value: nil, confidence: 0),
        startsAt: ExtractionField<Date> = .init(value: nil, confidence: 0),
        locationName: ExtractionField<String> = .init(value: nil, confidence: 0),
        sourceText: String
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.assignee = assignee
        self.dueAt = dueAt
        self.startsAt = startsAt
        self.locationName = locationName
        self.sourceText = sourceText
    }

    public var needsConfirmation: Bool {
        [
            kind.requiresConfirmation,
            title.requiresConfirmation,
            assignee.requiresConfirmation,
            dueAt.requiresConfirmation,
            startsAt.requiresConfirmation,
            locationName.requiresConfirmation
        ].contains(true)
    }
}
