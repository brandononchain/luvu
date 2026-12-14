import Foundation
import Auth
import LuvuCore

actor MessagesAPI {
    private let snapshot: SharedSessionSnapshot
    private let baseURL: URL
    private let apiKey: String
    private let auth: AuthClient

    /// Same session storage the companion app's Supabase client uses.
    private static func makeAuth(baseURL: URL, apiKey: String) -> AuthClient {
        AuthClient(
            url: baseURL.appendingPathComponent("auth/v1"),
            headers: ["apikey": apiKey],
            storageKey: SharedSessionBridge.authStorageKey,
            localStorage: KeychainLocalStorage(
                service: SharedSessionBridge.authKeychainService,
                accessGroup: SharedSessionBridge.appGroup
            ),
            autoRefreshToken: false
        )
    }

    /// True when a signed-in session exists in the shared keychain
    /// (it may be expired; requests refresh it on demand).
    static var hasStoredSession: Bool {
        guard
            let rawURL = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let baseURL = URL(string: rawURL),
            let apiKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String
        else { return false }
        return makeAuth(baseURL: baseURL, apiKey: apiKey).currentSession != nil
    }

    init(snapshot: SharedSessionSnapshot) throws {
        guard
            let rawURL = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let baseURL = URL(string: rawURL),
            let apiKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
            !apiKey.isEmpty
        else {
            throw APIError.missingConfiguration
        }

        self.snapshot = snapshot
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.auth = Self.makeAuth(baseURL: baseURL, apiKey: apiKey)
    }

    // MARK: - Capture

    func agent(
        text: String,
        threadID: UUID?
    ) async throws -> LuvuAgentTurn {
        var request = URLRequest(
            url: baseURL.appending(path: "/functions/v1/luvu-agent")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)

        request.httpBody = try JSONEncoder.luvu.encode(
            AgentTransportRequest(
                householdID: snapshot.householdID,
                message: text,
                timeZone: TimeZone.current.identifier,
                threadID: threadID
            )
        )

        let data = try await perform(request)
        return try JSONDecoder.luvu.decode(
            LuvuAgentTurn.self,
            from: data
        )
    }

    func extract(text: String) async throws -> [SharedItemProposal] {
        var request = URLRequest(
            url: baseURL.appending(path: "/functions/v1/extract-shared-items")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)

        request.httpBody = try JSONEncoder.luvu.encode(
            ExtractionTransportRequest(
                householdID: snapshot.householdID,
                sourceText: text,
                timeZone: TimeZone.current.identifier
            )
        )

        let data = try await perform(request)
        return try JSONDecoder.luvu
            .decode(ExtractionTransportResponse.self, from: data)
            .proposals
    }

    func create(proposal: SharedItemProposal) async throws -> CreatedItem {
        guard
            let kind = proposal.kind.value,
            let title = proposal.title.value
        else {
            throw APIError.invalidProposal
        }

        let members = try await householdMembers()

        let assigneeType: String
        let assigneeUserID: UUID?

        switch proposal.assignee.value ?? .unassigned {
        case .me:
            assigneeType = "member"
            assigneeUserID = snapshot.userID

        case .partner:
            if let partnerID = members.first(where: { $0.userID != snapshot.userID })?.userID {
                assigneeType = "member"
                assigneeUserID = partnerID
            } else {
                assigneeType = "unassigned"
                assigneeUserID = nil
            }

        case .together:
            assigneeType = "together"
            assigneeUserID = nil

        case .unassigned:
            assigneeType = "unassigned"
            assigneeUserID = nil
        }

        var request = URLRequest(
            url: baseURL.appending(path: "/rest/v1/shared_items")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")

        request.httpBody = try JSONEncoder.luvu.encode(
            CreateItemRequest(
                householdID: snapshot.householdID,
                kind: kind.rawValue,
                title: title,
                status: "active",
                assigneeType: assigneeType,
                assigneeUserID: assigneeUserID,
                dueAt: proposal.dueAt.value,
                startsAt: proposal.startsAt.value,
                locationName: proposal.locationName.value,
                createdBy: snapshot.userID
            )
        )

        let data = try await perform(request)
        guard var item = try JSONDecoder.luvu
            .decode([CreatedItem].self, from: data)
            .first
        else {
            throw APIError.emptyResponse
        }

        if kind == .plan {
            let planID = try await createPlan(
                proposal: proposal,
                title: title
            )
            try await linkItem(item.id, toPlan: planID)
            item.planID = planID
        } else if kind == .remember {
            try await createMemory(
                proposal: proposal,
                title: title
            )
        }

        return item
    }

    // MARK: - Transcript live state

    func fetchSnapshot(id: UUID) async throws -> TranscriptSnapshot {
        let item = try await fetchItem(id: id)

        let progress: PlanProgress?
        if let planID = item.planID {
            progress = try await fetchPlanProgress(planID: planID)
        } else {
            progress = nil
        }

        return TranscriptSnapshot(
            item: item,
            planProgress: progress
        )
    }

    func completeItem(id: UUID) async throws -> TranscriptSnapshot {
        var request = try itemRequest(id: id)
        request.httpMethod = "PATCH"
        try await addHeaders(to: &request)
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder.luvu.encode(
            TranscriptCompletionPatch(
                status: "completed",
                completedAt: .now
            )
        )

        _ = try await perform(request)

        let updated = try await fetchSnapshot(id: id)

        Task {
            try? await self.distillMemory(
                sourceType: "shared_item",
                sourceID: id,
                sourceText: [
                    "Completed shared item.",
                    "Kind: \(updated.item.kind).",
                    "Title: \(updated.item.title)."
                ].joined(separator: " ")
            )

            try? await self.observeOutcome(
                item: updated.item
            )
        }

        return updated
    }

    func respondToAsk(
        id: UUID,
        answer: AskAnswer
    ) async throws -> TranscriptSnapshot {
        var request = try itemRequest(id: id)
        request.httpMethod = "PATCH"
        try await addHeaders(to: &request)
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")

        request.httpBody = try JSONEncoder.luvu.encode(
            AskResponsePatch(
                status: answer == .later ? "snoozed" : "completed",
                responseText: answer.rawValue,
                responseUserID: snapshot.userID,
                responseAt: .now,
                completedAt: answer == .later ? nil : .now
            )
        )

        _ = try await perform(request)

        let updated = try await fetchSnapshot(id: id)

        Task {
            try? await self.distillMemory(
                sourceType: "feedback",
                sourceID: id,
                sourceText: [
                    "Shared question: \(updated.item.title).",
                    "Response: \(answer.rawValue)."
                ].joined(separator: " ")
            )
        }

        return updated
    }

    func updateTitle(
        id: UUID,
        title: String
    ) async throws -> TranscriptSnapshot {
        var request = try itemRequest(id: id)
        request.httpMethod = "PATCH"
        try await addHeaders(to: &request)
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder.luvu.encode(
            TranscriptTitlePatch(title: title)
        )

        _ = try await perform(request)
        return try await fetchSnapshot(id: id)
    }

    private func fetchItem(id: UUID) async throws -> TranscriptItem {
        var request = try itemRequest(id: id)
        try await addHeaders(to: &request)

        let data = try await perform(request)
        guard let item = try JSONDecoder.luvu
            .decode([TranscriptItem].self, from: data)
            .first
        else {
            throw APIError.emptyResponse
        }

        return item
    }

    private func fetchPlanProgress(planID: UUID) async throws -> PlanProgress {
        var components = URLComponents(
            url: baseURL.appending(path: "/rest/v1/plan_items"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "plan_id", value: "eq.\(planID.uuidString)"),
            URLQueryItem(name: "select", value: "id,title,completed_at,sort_order"),
            URLQueryItem(name: "order", value: "sort_order.asc")
        ]

        var request = URLRequest(url: components.url!)
        try await addHeaders(to: &request)

        let data = try await perform(request)
        let items = try JSONDecoder.luvu.decode(
            [TranscriptPlanItem].self,
            from: data
        )

        return PlanProgress(
            completed: items.filter { $0.completedAt != nil }.count,
            total: items.count,
            nextTitle: items.first(where: { $0.completedAt == nil })?.title
        )
    }

    // MARK: - First-class plan / memory creation

    private func createPlan(
        proposal: SharedItemProposal,
        title: String
    ) async throws -> UUID {
        var request = URLRequest(
            url: baseURL.appending(path: "/rest/v1/plans")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")

        request.httpBody = try JSONEncoder.luvu.encode(
            CreatePlanRequest(
                householdID: snapshot.householdID,
                title: title,
                notes: proposal.sourceText,
                startsAt: proposal.startsAt.value ?? proposal.dueAt.value,
                locationName: proposal.locationName.value,
                status: "active",
                createdBy: snapshot.userID
            )
        )

        let data = try await perform(request)
        guard let plan = try JSONDecoder.luvu
            .decode([CreatedPlan].self, from: data)
            .first
        else {
            throw APIError.emptyResponse
        }

        try? await indexSemanticMemory(
            sourceType: "plan",
            sourceID: plan.id,
            title: title,
            content: [
                title,
                proposal.sourceText,
                proposal.locationName.value
            ]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ". "),
            visibility: "shared",
            confidence: 1,
            importance: 0.62,
            metadata: [
                "status": "active"
            ]
        )

        return plan.id
    }

    private func linkItem(
        _ itemID: UUID,
        toPlan planID: UUID
    ) async throws {
        var request = try itemRequest(id: itemID)
        request.httpMethod = "PATCH"
        try await addHeaders(to: &request)
        request.httpBody = try JSONEncoder.luvu.encode(
            PlanLinkPatch(planID: planID)
        )
        _ = try await perform(request)
    }

    private func createMemory(
        proposal: SharedItemProposal,
        title: String
    ) async throws {
        var request = URLRequest(
            url: baseURL.appending(path: "/rest/v1/shared_memories")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)
        request.setValue(
            "return=representation",
            forHTTPHeaderField: "Prefer"
        )

        request.httpBody = try JSONEncoder.luvu.encode(
            CreateMemoryRequest(
                householdID: snapshot.householdID,
                kind: "fact",
                key: title,
                value: proposal.sourceText,
                visibility: "shared",
                sourceLabel: "Captured and confirmed in luvu",
                confidence: proposal.title.confidence,
                createdBy: snapshot.userID
            )
        )

        let data = try await perform(request)
        guard let memory = try JSONDecoder.luvu
            .decode([CreatedMemory].self, from: data)
            .first
        else {
            throw APIError.emptyResponse
        }

        try? await indexSemanticMemory(
            sourceType: "explicit_memory",
            sourceID: memory.id,
            title: title,
            content: "\(title): \(proposal.sourceText)",
            visibility: "shared",
            confidence: proposal.title.confidence,
            importance: 0.75,
            metadata: [
                "memory_kind": "fact",
                "provenance": "Captured and confirmed in luvu"
            ]
        )
    }

    private func indexSemanticMemory(
        sourceType: String,
        sourceID: UUID,
        title: String?,
        content: String,
        visibility: String,
        confidence: Double,
        importance: Double,
        metadata: [String: String]
    ) async throws {
        var request = URLRequest(
            url: baseURL.appending(path: "/functions/v1/memory-index")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)

        request.httpBody = try JSONEncoder.luvu.encode(
            MemoryIndexTransportRequest(
                householdID: snapshot.householdID,
                sourceType: sourceType,
                sourceID: sourceID,
                title: title,
                content: content,
                visibility: visibility,
                confidence: confidence,
                importance: importance,
                metadata: metadata
            )
        )

        _ = try await perform(request)
    }

    private func observeOutcome(
        item: TranscriptItem
    ) async throws {
        var request = URLRequest(
            url: baseURL.appending(path: "/functions/v1/observe-outcome")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)

        request.httpBody = try JSONEncoder.luvu.encode(
            OutcomeObservationTransportRequest(
                householdID: snapshot.householdID,
                sourceType: "shared_item",
                sourceID: item.id,
                label: item.title,
                scheduledAt: item.startsAt ?? item.dueAt,
                observedAt: .now,
                preparationMinutes: item.preparationMinutes,
                travelMinutes: item.travelMinutes,
                timeZone: TimeZone.current.identifier
            )
        )

        _ = try await perform(request)
    }

    private func distillMemory(
        sourceType: String,
        sourceID: UUID,
        sourceText: String
    ) async throws {
        var request = URLRequest(
            url: baseURL.appending(path: "/functions/v1/memory-distill")
        )
        request.httpMethod = "POST"
        try await addHeaders(to: &request)

        request.httpBody = try JSONEncoder.luvu.encode(
            MemoryDistillTransportRequest(
                householdID: snapshot.householdID,
                sourceType: sourceType,
                sourceID: sourceID,
                sourceText: sourceText
            )
        )

        _ = try await perform(request)
    }

    // MARK: - Helpers

    private func itemRequest(id: UUID) throws -> URLRequest {
        var components = URLComponents(
            url: baseURL.appending(path: "/rest/v1/shared_items"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "id", value: "eq.\(id.uuidString)"),
            URLQueryItem(
                name: "select",
                value: [
                    "id",
                    "title",
                    "kind",
                    "status",
                    "due_at",
                    "starts_at",
                    "location_name",
                    "plan_id",
                    "response_text",
                    "response_user_id",
                    "response_at",
                    "preparation_minutes",
                    "travel_minutes",
                    "target_arrival_at"
                ].joined(separator: ",")
            ),
            URLQueryItem(name: "limit", value: "1")
        ]

        guard let url = components.url else {
            throw APIError.invalidResponse
        }

        return URLRequest(url: url)
    }

    private func householdMembers() async throws -> [Member] {
        var components = URLComponents(
            url: baseURL.appending(path: "/rest/v1/household_members"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(
                name: "household_id",
                value: "eq.\(snapshot.householdID.uuidString)"
            ),
            URLQueryItem(
                name: "select",
                value: "user_id,display_name"
            )
        ]

        var request = URLRequest(url: components.url!)
        try await addHeaders(to: &request)

        let data = try await perform(request)
        return try JSONDecoder.luvu.decode([Member].self, from: data)
    }

    private func addHeaders(to request: inout URLRequest) async throws {
        // Refreshes (and rotates in the shared keychain) when expired.
        let accessToken: String
        do {
            accessToken = try await auth.session.accessToken
        } catch {
            throw APIError.signedOut
        }

        request.setValue(apiKey, forHTTPHeaderField: "apikey")
        request.setValue(
            "Bearer \(accessToken)",
            forHTTPHeaderField: "Authorization"
        )
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )
    }

    private func perform(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard 200..<300 ~= http.statusCode else {
            throw APIError.server(
                status: http.statusCode,
                body: String(data: data, encoding: .utf8) ?? ""
            )
        }

        return data
    }

    enum APIError: LocalizedError {
        case missingConfiguration
        case invalidProposal
        case invalidResponse
        case emptyResponse
        case signedOut
        case server(status: Int, body: String)

        var errorDescription: String? {
            switch self {
            case .missingConfiguration:
                return "luvu is not configured yet."
            case .invalidProposal:
                return "luvu needs a little more detail."
            case .invalidResponse:
                return "luvu could not reach your shared space."
            case .emptyResponse:
                return "luvu did not receive the saved item."
            case .signedOut:
                return "Open luvu to reconnect."
            case let .server(status, _):
                return "luvu server error (\(status))."
            }
        }
    }
}

// MARK: - Transport

private struct AgentTransportRequest: Encodable {
    let householdID: UUID
    let message: String
    let timeZone: String
    let threadID: UUID?
}

private struct ExtractionTransportRequest: Encodable {
    let householdID: UUID
    let sourceText: String
    let timeZone: String
}

private struct ExtractionTransportResponse: Decodable {
    let proposals: [SharedItemProposal]
}

private struct Member: Decodable {
    let userID: UUID
    let displayName: String

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case displayName = "display_name"
    }
}

private struct CreateItemRequest: Encodable {
    let householdID: UUID
    let kind: String
    let title: String
    let status: String
    let assigneeType: String
    let assigneeUserID: UUID?
    let dueAt: Date?
    let startsAt: Date?
    let locationName: String?
    let createdBy: UUID

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case kind
        case title
        case status
        case assigneeType = "assignee_type"
        case assigneeUserID = "assignee_user_id"
        case dueAt = "due_at"
        case startsAt = "starts_at"
        case locationName = "location_name"
        case createdBy = "created_by"
    }
}

private struct CreatePlanRequest: Encodable {
    let householdID: UUID
    let title: String
    let notes: String
    let startsAt: Date?
    let locationName: String?
    let status: String
    let createdBy: UUID

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case title
        case notes
        case startsAt = "starts_at"
        case locationName = "location_name"
        case status
        case createdBy = "created_by"
    }
}

private struct CreateMemoryRequest: Encodable {
    let householdID: UUID
    let kind: String
    let key: String
    let value: String
    let visibility: String
    let sourceLabel: String
    let confidence: Double
    let createdBy: UUID

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case kind
        case key
        case value
        case visibility
        case sourceLabel = "source_label"
        case confidence
        case createdBy = "created_by"
    }
}

struct CreatedItem: Decodable, Sendable {
    let id: UUID
    let title: String
    let kind: String
    var planID: UUID?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case kind
        case planID = "plan_id"
    }
}

private struct CreatedPlan: Decodable {
    let id: UUID
}

private struct CreatedMemory: Decodable {
    let id: UUID
}

private struct OutcomeObservationTransportRequest: Encodable {
    let householdID: UUID
    let sourceType: String
    let sourceID: UUID
    let label: String
    let scheduledAt: Date?
    let observedAt: Date
    let preparationMinutes: Int?
    let travelMinutes: Int?
    let timeZone: String
}

private struct MemoryDistillTransportRequest: Encodable {
    let householdID: UUID
    let sourceType: String
    let sourceID: UUID
    let sourceText: String
}

private struct MemoryIndexTransportRequest: Encodable {
    let householdID: UUID
    let sourceType: String
    let sourceID: UUID
    let title: String?
    let content: String
    let visibility: String
    let confidence: Double
    let importance: Double
    let metadata: [String: String]
}

struct TranscriptSnapshot: Sendable {
    let item: TranscriptItem
    let planProgress: PlanProgress?

    var leaveBy: Date? {
        guard
            item.travelMinutes > 0,
            let arrival = item.targetArrivalAt ?? item.startsAt
        else {
            return nil
        }

        return arrival.addingTimeInterval(
            TimeInterval(-item.travelMinutes * 60)
        )
    }

    var minutesUntilLeave: Int? {
        guard let leaveBy else { return nil }
        return Int(ceil(leaveBy.timeIntervalSinceNow / 60))
    }
}

struct PlanProgress: Sendable {
    let completed: Int
    let total: Int
    let nextTitle: String?

    var fraction: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }
}

struct TranscriptItem: Decodable, Sendable {
    let id: UUID
    let title: String
    let kind: String
    let status: String
    let dueAt: Date?
    let startsAt: Date?
    let locationName: String?
    let planID: UUID?
    let responseText: String?
    let responseUserID: UUID?
    let responseAt: Date?
    let preparationMinutes: Int
    let travelMinutes: Int
    let targetArrivalAt: Date?

    var isCompleted: Bool {
        status == "completed"
    }

    var kindLabel: String {
        switch kind {
        case "do": return "Do"
        case "be": return "Be"
        case "plan": return "Plan"
        case "remember": return "Remember"
        case "ask": return "Ask"
        default: return kind.capitalized
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case kind
        case status
        case dueAt = "due_at"
        case startsAt = "starts_at"
        case locationName = "location_name"
        case planID = "plan_id"
        case responseText = "response_text"
        case responseUserID = "response_user_id"
        case responseAt = "response_at"
        case preparationMinutes = "preparation_minutes"
        case travelMinutes = "travel_minutes"
        case targetArrivalAt = "target_arrival_at"
    }
}

private struct TranscriptPlanItem: Decodable {
    let id: UUID
    let title: String
    let completedAt: Date?
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case completedAt = "completed_at"
        case sortOrder = "sort_order"
    }
}

enum AskAnswer: String, Equatable, Sendable {
    case yes = "Yes"
    case no = "No"
    case later = "Later"
}

private struct TranscriptCompletionPatch: Encodable {
    let status: String
    let completedAt: Date

    enum CodingKeys: String, CodingKey {
        case status
        case completedAt = "completed_at"
    }
}

private struct AskResponsePatch: Encodable {
    let status: String
    let responseText: String
    let responseUserID: UUID
    let responseAt: Date
    let completedAt: Date?

    enum CodingKeys: String, CodingKey {
        case status
        case responseText = "response_text"
        case responseUserID = "response_user_id"
        case responseAt = "response_at"
        case completedAt = "completed_at"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(status, forKey: .status)
        try container.encode(responseText, forKey: .responseText)
        try container.encode(responseUserID, forKey: .responseUserID)
        try container.encode(responseAt, forKey: .responseAt)

        if let completedAt {
            try container.encode(completedAt, forKey: .completedAt)
        } else {
            try container.encodeNil(forKey: .completedAt)
        }
    }
}

private struct TranscriptTitlePatch: Encodable {
    let title: String
}

private struct PlanLinkPatch: Encodable {
    let planID: UUID

    enum CodingKeys: String, CodingKey {
        case planID = "plan_id"
    }
}

private extension JSONEncoder {
    static var luvu: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var luvu: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
