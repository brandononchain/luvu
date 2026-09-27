import Foundation
import Supabase

enum SupabaseProvider {
    static let client: SupabaseClient = {
        let config = (try? AppConfiguration.load()) ?? .production
        return SupabaseClient(
            supabaseURL: config.supabaseURL,
            supabaseKey: config.supabaseAnonKey
        )
    }()
}
