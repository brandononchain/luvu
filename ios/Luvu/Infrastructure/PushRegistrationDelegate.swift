import UIKit
import UserNotifications
import Supabase

final class PushRegistrationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self

        Task { @MainActor in
            let granted = try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])

            if granted == true {
                application.registerForRemoteNotifications()
            }
        }

        return true
    }

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        Task { await persist(token: token) }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        #if DEBUG
        print("luvu APNs registration failed: \(error.localizedDescription)")
        #endif
    }

    private func persist(token: String) async {
        let supabase = SupabaseProvider.client

        guard let userID = supabase.auth.currentUser?.id else { return }

        do {
            let householdID: UUID? = try await supabase
                .rpc("current_household_id")
                .execute()
                .value

            guard let householdID else { return }

            try await supabase
                .from("device_registrations")
                .upsert(
                    DeviceRegistrationRecord(
                        householdID: householdID,
                        userID: userID,
                        platform: "ios",
                        pushToken: token,
                        appVersion: Bundle.main.object(
                            forInfoDictionaryKey: "CFBundleShortVersionString"
                        ) as? String
                    ),
                    onConflict: "user_id,push_token"
                )
                .execute()
        } catch {
            #if DEBUG
            print("luvu push token persistence failed: \(error.localizedDescription)")
            #endif
        }
    }
}

private struct DeviceRegistrationRecord: Encodable {
    let householdID: UUID
    let userID: UUID
    let platform: String
    let pushToken: String
    let appVersion: String?

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case userID = "user_id"
        case platform
        case pushToken = "push_token"
        case appVersion = "app_version"
    }
}
