import Foundation
import Supabase
import LuvuCore

enum SupabaseProvider {
    static let client: SupabaseClient = {
        let config = (try? AppConfiguration.load()) ?? .production
        return SupabaseClient(
            supabaseURL: config.supabaseURL,
            supabaseKey: config.supabaseAnonKey,
            options: SupabaseClientOptions(
                auth: .init(
                    // Shared with the Messages extension through the App Group
                    // keychain so both processes see one rotating session.
                    storage: KeychainLocalStorage(
                        service: SharedSessionBridge.authKeychainService,
                        accessGroup: SharedSessionBridge.appGroup
                    ),
                    storageKey: SharedSessionBridge.authStorageKey
                )
            )
        )
    }()
}
