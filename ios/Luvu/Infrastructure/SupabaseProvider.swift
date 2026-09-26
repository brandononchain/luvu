import Foundation
import Supabase

enum SupabaseProvider {
    static let client: SupabaseClient = {
        do {
            let config = try AppConfiguration.load()
            return SupabaseClient(
                supabaseURL: config.supabaseURL,
                supabaseKey: config.supabaseAnonKey
            )
        } catch {
            fatalError("luvu configuration error: \(error.localizedDescription)")
        }
    }()
}
