import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        Group {
            switch session.phase {
            case .loading:
                LaunchView()
                    .transition(.opacity)

            case .signedOut:
                AuthView()
                    .transition(LuvuMotion.screenChange)

            case .needsPairing:
                PairingView()
                    .transition(LuvuMotion.screenChange)

            case .ready:
                SharedLifeTabView()
                    .transition(LuvuMotion.screenChange)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LuvuTheme.ivory.ignoresSafeArea())
        .foregroundStyle(LuvuTheme.cocoa)
        .animation(LuvuMotion.screen, value: session.phase)
        .onOpenURL { url in
            session.handle(url: url)
        }
        .sheet(isPresented: $session.needsNewPassword) {
            SetNewPasswordSheet()
                .environmentObject(session)
        }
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
        .alert(
            "One more thing",
            isPresented: Binding(
                get: { session.noticeMessage != nil },
                set: { if !$0 { session.noticeMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { session.noticeMessage = nil }
        } message: {
            Text(session.noticeMessage ?? "")
        }
    }
}

/// Calm branded launch state while the session restores.
private struct LaunchView: View {
    @State private var breathing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        LuvuWordmark(height: 44)
            .opacity(breathing ? 1 : 0.55)
            .scaleEffect(breathing || reduceMotion ? 1 : 0.97)
            .onAppear {
                guard !reduceMotion else { breathing = true; return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                    breathing = true
                }
            }
            .accessibilityLabel("Loading luvu")
    }
}
