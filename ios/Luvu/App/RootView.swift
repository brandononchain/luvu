import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        Group {
            switch session.phase {
            case .loading:
                ProgressView()
                    .tint(LuvuTheme.cocoa)

            case .signedOut:
                AuthView()

            case .needsPairing:
                PairingView()

            case .ready:
                SharedLifeTabView()
            }
        }
        .background(LuvuTheme.ivory.ignoresSafeArea())
        .foregroundStyle(LuvuTheme.cocoa)
        .animation(.easeInOut(duration: 0.2), value: session.phase)\n        .onOpenURL { url in\n            session.handle(url: url)\n        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { session.errorMessage != nil },
                set: { if !$0 { session.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { session.errorMessage = nil }
        } message: {
            Text(session.errorMessage ?? "")
        }
    }
}
