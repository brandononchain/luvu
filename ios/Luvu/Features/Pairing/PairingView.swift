import SwiftUI

struct PairingView: View {
    @EnvironmentObject private var store: HouseholdStore

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("♡")
                .font(.system(size: 54))
                .foregroundStyle(LuvuTheme.ink)

            VStack(spacing: 10) {
                Text("life works better together")
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)

                Text("Pair with your person to share plans, tasks, reminders, and the little things that usually get lost in chat.")
                    .font(.system(size: 16))
                    .foregroundStyle(LuvuTheme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
            }

            Button("Pair with my person") {
                store.isPaired = true
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(LuvuTheme.ink)
            .clipShape(RoundedRectangle(cornerRadius: 18))

            Text("You’ll both see the same shared items. Nothing is added without your action.")
                .font(.system(size: 13))
                .foregroundStyle(LuvuTheme.muted)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(24)
        .foregroundStyle(LuvuTheme.ink)
    }
}
