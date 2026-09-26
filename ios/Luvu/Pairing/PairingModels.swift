import Foundation

struct HouseholdInvite: Decodable, Sendable {
    let householdID: UUID
    let inviteCode: String
    let expiresAt: Date
}

struct CreateHouseholdRequest: Encodable {
    let displayName: String
}

struct AcceptInviteRequest: Encodable {
    let inviteCode: String
    let displayName: String
}
