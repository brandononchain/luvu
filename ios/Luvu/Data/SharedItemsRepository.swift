import Foundation
import LuvuCore

protocol SharedItemsRepository: Sendable {
    func list(householdID: UUID) async throws -> [SharedItem]
    func create(_ item: SharedItem) async throws -> SharedItem
    func update(_ item: SharedItem) async throws -> SharedItem
}

actor SupabaseSharedItemsRepository: SharedItemsRepository {
    private let client: SupabaseHTTPClient
    private let currentUserID: UUID
    private let partnerUserID: UUID?

    init(
        client: SupabaseHTTPClient,
        currentUserID: UUID,
        partnerUserID: UUID?
    ) {
        self.client = client
        self.currentUserID = currentUserID
        self.partnerUserID = partnerUserID
    }

    func list(householdID: UUID) async throws -> [SharedItem] {
        let rows: [SharedItemRecord] = try await client.request(
            path: "/rest/v1/shared_items",
            query: [
                URLQueryItem(name: "household_id", value: "eq.\(householdID.uuidString)"),
                URLQueryItem(name: "order", value: "updated_at.desc")
            ],
            response: [SharedItemRecord].self
        )

        return rows.map { $0.domain(currentUserID: currentUserID) }
    }

    func create(_ item: SharedItem) async throws -> SharedItem {
        let write = SharedItemWriteRecord(
            item: item,
            currentUserID: currentUserID,
            partnerUserID: partnerUserID
        )

        let rows: [SharedItemRecord] = try await client.request(
            path: "/rest/v1/shared_items",
            method: "POST",
            body: write,
            headers: ["Prefer": "return=representation"],
            response: [SharedItemRecord].self
        )

        guard let created = rows.first else {
            throw RepositoryError.emptyResponse
        }
        return created.domain(currentUserID: currentUserID)
    }

    func update(_ item: SharedItem) async throws -> SharedItem {
        let write = SharedItemWriteRecord(
            item: item,
            currentUserID: currentUserID,
            partnerUserID: partnerUserID
        )

        let rows: [SharedItemRecord] = try await client.request(
            path: "/rest/v1/shared_items",
            method: "PATCH",
            body: write,
            query: [URLQueryItem(name: "id", value: "eq.\(item.id.uuidString)")],
            headers: ["Prefer": "return=representation"],
            response: [SharedItemRecord].self
        )

        guard let updated = rows.first else {
            throw RepositoryError.emptyResponse
        }
        return updated.domain(currentUserID: currentUserID)
    }

    enum RepositoryError: LocalizedError {
        case emptyResponse

        var errorDescription: String? {
            "The server returned no shared item."
        }
    }
}
