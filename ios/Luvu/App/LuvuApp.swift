import SwiftUI
import LuvuCore

@main
struct LuvuApp: App {
    @StateObject private var store = HouseholdStore.preview

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(LuvuTheme.ink)
        }
    }
}
