import Foundation

struct AppConfiguration: Sendable {
    let supabaseURL: URL
    let supabaseAnonKey: String

    static func load(bundle: Bundle = .main) throws -> AppConfiguration {
        guard
            let rawURL = bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let url = URL(string: rawURL),
            !rawURL.isEmpty,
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
            "Missing SUPABASE_URL or SUPABASE_ANON_KEY configuration."
        }
    }
}
