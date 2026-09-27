import Foundation

struct AppConfiguration: Sendable {
    let supabaseURL: URL
    let supabaseAnonKey: String

    static let production: AppConfiguration = {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "efahmncbcfwqdoruubrl.supabase.co"

        guard let url = components.url else {
            // This is a compile-time constant host and should never fail.
            preconditionFailure("Invalid production Supabase URL.")
        }

        return AppConfiguration(
            supabaseURL: url,
            supabaseAnonKey: "sb_publishable_nZk7QrUAHvPwERRLKN2oCg_BDNf8FXl"
        )
    }()

    static func load(bundle: Bundle = .main) throws -> AppConfiguration {
        guard
            let rawURL = bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let url = URL(string: rawURL),
            url.scheme == "https",
            url.host != nil,
            let anonKey = bundle.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
            !anonKey.isEmpty
        else {
            throw ConfigurationError.missingSupabaseConfiguration
        }

        return AppConfiguration(
            supabaseURL: url,
            supabaseAnonKey: anonKey
        )
    }

    enum ConfigurationError: LocalizedError {
        case missingSupabaseConfiguration

        var errorDescription: String? {
            "Missing or invalid SUPABASE_URL / SUPABASE_ANON_KEY configuration."
        }
    }
}
