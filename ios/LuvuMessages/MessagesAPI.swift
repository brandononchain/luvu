import Foundation
import LuvuCore

actor MessagesAPI {
    private let snapshot: SharedSessionSnapshot
    private let baseURL: URL
    private let apiKey: String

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
    }

    func extract(text: String) async throws -> [SharedItemProposal] {
        var request = URLRequest(
            url: baseURL.appending(path: "/functions/v1/extract-shared-items")
        )
        request.httpMethod = "POST"
        addHeaders(to: &request)

        request.httpBody = try JSONEncoder().encode(
            ExtractionTransportRequest(
                householdID: snapshot.householdID,
                sourceText: text,
                timeZone: TimeZone.current.identifier
            )
        )

        let data = try await perform(request)
        return try JSONDecoder.luvu.decode(ExtractionTransportResponse.self, from: data).proposals
    }

    func fetchItem(id: UUID) async throws -> TranscriptItem {
        var components = URLComponents(
            url: baseURL.appending(path: "/rest/v1/shared_items"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "id", value: "eq.\(id.uuidString)"),
            URLQueryItem(
                name: "select",
                value: "id,title,kind,status,due_at,starts_at,location_name"
            ),
            URLQueryItem(name: "limit", value: "1")
        ]

        var request = URLRequest(url: components.url!)
        addHeaders(to: &request)

        let data = try await perform(request)
        guard let item = try JSONDecoder.luvu
            .decode([TranscriptItem].self, from: data)
            .first
        else {
            throw APIError.emptyResponse
        }

        return item
    }

    func completeItem(id: UUID) async throws -> TranscriptItem {
        var components = URLComponents(
            url: baseURL.appending(path: "/rest/v1/shared_items"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "id", value: "eq.\(id.uuidString)")
        ]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "PATCH"
        addHeaders(to: &request)
        request.setValue("return=representation", forHTTPHeaderField: "Prefer")

        request.httpBody = try JSONEncoder.luvu.encode(
            TranscriptCompletionPatch(
                status: "completed",
                completedAt: .now
            )
        )

        let data = try await perform(request)
        guard let item = try JSONDecoder.luvu
            .decode([TranscriptItem].self, from: data)
            .first
        else {
            throw APIError.emptyResponse
        }

        return item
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
        addHeaders(to: &request)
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
        guard let item = try JSONDecoder.luvu.decode([CreatedItem].self, from: data).first else {
            throw APIError.emptyResponse
        }

        if kind == .plan {
            try await createPlan(proposal: proposal, title: title)
        } else if kind == .remember {
            try await createMemory(proposal: proposal, title: title)
        }

        return item
    }

    private func createPlan(
        proposal: SharedItemProposal,
        title: String
    ) async throws {
        var request = URLRequest(url: baseURL.appending(path: "/rest/v1/plans"))
        request.httpMethod = "POST"
        addHeaders(to: &request)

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

        _ = try await perform(request)
    }

    private func createMemory(
        proposal: SharedItemProposal,
        title: String
    ) async throws {
        var request = URLRequest(url: baseURL.appending(path: "/rest/v1/shared_memories"))
        request.httpMethod = "POST"
        addHeaders(to: &request)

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

        _ = try await perform(request)
    }

    private func householdMembers() async throws -> [Member] {
        var components = URLComponents(
            url: baseURL.appending(path: "/rest/v1/household_members"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "household_id", value: "eq.\(snapshot.householdID.uuidString)"),
            URLQueryItem(name: "select", value: "user_id,display_name")
        ]

        var request = URLRequest(url: components.url!)
        addHeaders(to: &request)
        let data = try await perform(request)
        return try JSONDecoder.luvu.decode([Member].self, from: data)
    }

    private func addHeaders(to request: inout URLRequest) {
        request.setValue(apiKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(snapshot.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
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
        case server(status: Int, body: String)

        var errorDescription: String? {
            switch self {
            case .missingConfiguration: return "luvu is not configured yet."
            case .invalidProposal: return "luvu needs a little more detail."
            case .invalidResponse: return "luvu could not reach your shared space."
            case .emptyResponse: return "luvu did not receive the saved item."
            case let .server(status, _): return "luvu server error (\(status))."
            }
        }
    }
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
        case title, notes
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
        case kind, key, value, visibility
        case sourceLabel = "source_label"
        case confidence
        case createdBy = "created_by"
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
        case id, title, kind, status
        case dueAt = "due_at"
        case startsAt = "starts_at"
        case locationName = "location_name"
    }
}

private struct TranscriptCompletionPatch: Encodable {
    let status: String
    let completedAt: Date

    enum CodingKeys: String, CodingKey {
        case status
        case completedAt = "completed_at"
    }
}

struct CreatedItem: Decodable, Sendable {
    let id: UUID
    let title: String
    let kind: String

    enum CodingKeys: String, CodingKey {
        case id, title, kind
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
