import Foundation

public struct SharedSessionSnapshot: Codable, Sendable {
    public let accessToken: String
    public let refreshToken: String
    public let userID: UUID
    public let householdID: UUID
    public let partnerName: String?
    public let expiresAt: Date?

    public init(
        accessToken: String,
        refreshToken: String,
        userID: UUID,
        householdID: UUID,
        partnerName: String?,
        expiresAt: Date?
    ) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.userID = userID
        self.householdID = householdID
        self.partnerName = partnerName
        self.expiresAt = expiresAt
    }
}

public enum SharedSessionBridge {
    public static let appGroup = "group.my.luvu.shared"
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
