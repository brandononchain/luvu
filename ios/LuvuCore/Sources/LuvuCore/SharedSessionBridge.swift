import Foundation

/// Household context the companion app shares with the Messages extension.
///
/// Auth tokens are deliberately NOT part of this snapshot. Both processes use
/// one Supabase auth session stored in the shared App Group keychain
/// (`SharedSessionBridge.authKeychainService` / `authStorageKey`), so either
/// side can refresh it and the other immediately sees the rotated tokens.
public struct SharedSessionSnapshot: Codable, Sendable {
    public let userID: UUID
    public let householdID: UUID
    public let partnerName: String?

    public init(
        userID: UUID,
        householdID: UUID,
        partnerName: String?
    ) {
        self.userID = userID
        self.householdID = householdID
        self.partnerName = partnerName
    }
}

public enum SharedSessionBridge {
    public static let appGroup = "group.my.luvu.shared"
    /// Keychain service for the shared Supabase auth session (App Group access group).
    public static let authKeychainService = "my.luvu.auth"
    /// Storage key for the shared Supabase auth session.
    public static let authStorageKey = "luvu.auth.session"
    private static let filename = "luvu-session.json"

    public static func write(_ snapshot: SharedSessionSnapshot) throws {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup
        ) else {
            throw BridgeError.missingContainer
        }

        let url = container.appendingPathComponent(filename)
        let data = try JSONEncoder().encode(snapshot)

        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    public static func read() throws -> SharedSessionSnapshot? {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup
        ) else {
            throw BridgeError.missingContainer
        }

        let url = container.appendingPathComponent(filename)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }

        return try JSONDecoder().decode(
            SharedSessionSnapshot.self,
            from: Data(contentsOf: url)
        )
    }

    public static func clear() {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup
        ) else { return }
        try? FileManager.default.removeItem(
            at: container.appendingPathComponent(filename)
        )
    }

    public enum BridgeError: LocalizedError {
        case missingContainer
        public var errorDescription: String? { "luvu shared app-group container is unavailable." }
    }
}
