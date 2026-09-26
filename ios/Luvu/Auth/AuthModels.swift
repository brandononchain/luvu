import Foundation

struct AuthSession: Codable, Equatable, Sendable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int
    let tokenType: String
    let user: AuthUser
}

struct AuthUser: Codable, Equatable, Sendable {
    let id: UUID
    let email: String?
}

struct AuthCredentials: Encodable, Sendable {
    let email: String
    let password: String
}
