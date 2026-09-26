import Foundation

protocol PairingServicing: Sendable {
    func createHousehold(displayName: String) async throws -> HouseholdInvite
    func acceptInvite(code: String, displayName: String) async throws -> UUID
    func currentHouseholdID() async throws -> UUID?
}

actor PairingService: PairingServicing {
    private let client: SupabaseHTTPClient

    init(client: SupabaseHTTPClient) {
        self.client = client
    }

    func createHousehold(displayName: String) async throws -> HouseholdInvite {
        let rows: [HouseholdInvite] = try await client.request(
            path: "/rest/v1/rpc/create_household_with_invite",
            method: "POST",
            body: CreateHouseholdRequest(displayName: displayName),
            response: [HouseholdInvite].self
        )

        guard let invite = rows.first else {
            throw PairingError.missingInvite
        }
        return invite
    }

    func acceptInvite(code: String, displayName: String) async throws -> UUID {
        struct Response: Decodable { let value: UUID }
        let data: UUID = try await client.request(
            path: "/rest/v1/rpc/accept_household_invite",
            method: "POST",
            body: AcceptInviteRequest(inviteCode: code, displayName: displayName),
            response: UUID.self
        )
        return data
    }

    func currentHouseholdID() async throws -> UUID? {
        try await client.request(
            path: "/rest/v1/rpc/current_household_id",
            method: "POST",
            response: UUID?.self
        )
    }

    enum PairingError: LocalizedError {
        case missingInvite

        var errorDescription: String? {
            "The server did not return an invite."
        }
    }
}
