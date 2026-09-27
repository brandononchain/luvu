import AuthenticationServices
import CryptoKit
import Security
import SwiftUI

struct AppleSignInView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var rawNonce: String?

    var body: some View {
        SignInWithAppleButton(.continue) { request in
            let nonce = Self.randomNonce()
            rawNonce = nonce
            request.requestedScopes = [.fullName, .email]
            request.nonce = Self.sha256(nonce)
        } onCompletion: { result in
            switch result {
            case .success(let authorization):
                guard
                    let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                    let tokenData = credential.identityToken,
                    let idToken = String(data: tokenData, encoding: .utf8),
                    let rawNonce
                else {
                    session.errorMessage = "Apple sign in did not return a valid identity token. Please try again."
                    return
                }

                Task {
                    await session.signInWithApple(
                        idToken: idToken,
                        nonce: rawNonce
                    )
                }

            case .failure(let error):
                if let appleError = error as? ASAuthorizationError,
                   appleError.code == .canceled {
                    return
                }

                session.errorMessage = "Apple sign in failed: \(error.localizedDescription)"
            }
        }
        .signInWithAppleButtonStyle(.black)
        .frame(height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityLabel("Continue with Apple")
    }

    private static func sha256(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8))
            .compactMap { String(format: "%02x", $0) }
            .joined()
    }

    private static func randomNonce(length: Int = 32) -> String {
        precondition(length > 0)
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length

        while remaining > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            let status = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
            guard status == errSecSuccess else {
                return UUID().uuidString.replacingOccurrences(of: "-", with: "")
            }

            for random in randoms where remaining > 0 {
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remaining -= 1
                }
            }
        }

        return result
    }
}
