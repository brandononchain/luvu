import Foundation
import LuvuCore

protocol SharedItemsRepository: Sendable {
    func list(householdID: UUID) async throws -> [SharedItem]
    func create(_ item: SharedItem) async throws -> SharedItem
    func update(_ item: SharedItem) async throws -> SharedItem
}

actor SupabaseSharedItemsRepository: SharedItemsRepository {
    private let client: SupabaseHTTPClient

    init(client: SupabaseHTTPClient) {
        self.client = client
    }

    func list(householdID: UUID) async throws -> [SharedItem] {
        try await client.request(
            path: "/rest/v1/shared_items",
            query: [
                URLQueryItem(name: "household_id", value: "eq.\(householdID.uuidString)"),
                URLQueryItem(name: "order", value: "updated_at.desc")
            ],
            response: [SharedItem].self
        )
    }

    func create(_ item: SharedItem) async throws -> SharedItem {
        let rows: [SharedItem] = try await client.request(
            path: "/rest/v1/shared_items",
            method: "POST",
            body: item,
            response: [SharedItem].self
        )
        guard let created = rows.first else { throw RepositoryError.emptyResponse }
        return created
    }

    func update(_ item: SharedItem) async throws -> SharedItem {
        let rows: [SharedItem] = try await client.request(
            path: "/rest/v1/shared_items",
            method: "PATCH",
            body: item,
            query: [URLQueryItem(name: "id", value: "eq.\(item.id.uuidString)")],
            response: [SharedItem].self
        )
        guard let updated = rows.first else { throw RepositoryError.emptyResponse }
        return updated
    }

    enum RepositoryError: LocalizedError {
        case emptyResponse

        var errorDescription: String? {
            "The server returned no shared item."
        }
    }
}
