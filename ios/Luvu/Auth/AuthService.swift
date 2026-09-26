import Foundation

protocol AuthServicing: Sendable {
    func signUp(email: String, password: String) async throws -> AuthSession
    func signIn(email: String, password: String) async throws -> AuthSession
}

actor AuthService: AuthServicing {
    private let client: SupabaseHTTPClient

    init(client: SupabaseHTTPClient) {
        self.client = client
    }

    func signUp(email: String, password: String) async throws -> AuthSession {
        let session: AuthSession = try await client.request(
            path: "/auth/v1/signup",
            method: "POST",
            body: AuthCredentials(email: email, password: password),
            response: AuthSession.self
        )
        await client.setAccessToken(session.accessToken)
        return session
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        let session: AuthSession = try await client.request(
            path: "/auth/v1/token",
            method: "POST",
            body: AuthCredentials(email: email, password: password),
            query: [URLQueryItem(name: "grant_type", value: "password")],
            response: AuthSession.self
        )
        await client.setAccessToken(session.accessToken)
        return session
    }
}
