import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: HouseholdStore

    var body: some View {
        Group {
            if store.isPaired {
                HomeView()
            } else {
                PairingView()
            }
        }
        .background(LuvuTheme.cream.ignoresSafeArea())
    }
}
