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
        .animation(.easeInOut(duration: 0.2), value: session.phase)
        .onOpenURL { url in
            session.handle(url: url)
        }
        .alert(
            "luvu couldn’t do that",
            isPresented: Binding(
                get: { session.errorMessage != nil },
                set: { if !$0 { session.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { session.errorMessage = nil }
        } message: {
            Text(session.errorMessage ?? "")
        }
        .alert(
            "Almost there",
            isPresented: Binding(
                get: { session.noticeMessage != nil },
                set: { if !$0 { session.noticeMessage = nil } }
            )
        ) {
            Button("Got it", role: .cancel) { session.noticeMessage = nil }
        } message: {
            Text(session.noticeMessage ?? "")
        }
    }
}
