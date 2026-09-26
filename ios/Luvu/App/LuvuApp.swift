import SwiftUI

@main
struct LuvuApp: App {
    @UIApplicationDelegateAdaptor(PushRegistrationDelegate.self)
    private var pushDelegate

    @StateObject private var sessionStore = SessionStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(sessionStore)
                .tint(LuvuTheme.cocoa)
                .task {
                    await sessionStore.bootstrap()
                }
        }
    }
}
