import Foundation
import LuvuCore

struct ExtractionRequest: Encodable {
    let householdID: UUID
    let sourceText: String
    let timeZone: String
}

struct ExtractionResponse: Decodable {
    let proposals: [SharedItemProposal]
}

protocol AIProposalServicing: Sendable {
    func extract(
        householdID: UUID,
        text: String,
        timeZone: TimeZone
    ) async throws -> [SharedItemProposal]
}

actor AIProposalService: AIProposalServicing {
    private let client: SupabaseHTTPClient

    init(client: SupabaseHTTPClient) {
        self.client = client
    }

    func extract(
        householdID: UUID,
        text: String,
        timeZone: TimeZone = .current
    ) async throws -> [SharedItemProposal] {
        let result: ExtractionResponse = try await client.request(
            path: "/functions/v1/extract-shared-items",
            method: "POST",
            body: ExtractionRequest(
                householdID: householdID,
                sourceText: text,
                timeZone: timeZone.identifier
            ),
            response: ExtractionResponse.self
        )
        return result.proposals
    }
}
