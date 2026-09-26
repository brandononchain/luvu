import SwiftUI

@main
struct LuvuApp: App {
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
