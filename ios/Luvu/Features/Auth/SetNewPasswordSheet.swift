import SwiftUI

/// Shown after a password-reset link opens luvu and signs the person in.
struct SetNewPasswordSheet: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var password = ""
    @State private var confirm = ""
    @FocusState private var focused: Bool

    private var isValid: Bool {
        password.count >= 6 && password == confirm
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Choose a new password")
                    .font(.system(size: 26, weight: .medium, design: .serif))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text("You’re signed in. Set a password you’ll use next time.")
                    .font(.system(size: 14))
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            SecureField("New password", text: $password)
                .textContentType(.newPassword)
                .focused($focused)
                .luvuInput()

            SecureField("Confirm new password", text: $confirm)
                .textContentType(.newPassword)
                .submitLabel(.done)
                .onSubmit(save)
                .luvuInput()

            Text(
                !confirm.isEmpty && password != confirm
                    ? "Passwords don’t match yet."
                    : "Use at least 6 characters."
            )
            .font(.system(size: 11.5))
            .foregroundStyle(LuvuTheme.textSecondary)
            .animation(LuvuMotion.quick, value: password == confirm)

            Button(action: save) {
                LuvuPrimaryButtonLabel(
                    title: "Save password",
                    icon: "checkmark",
                    loading: session.isWorking
                )
            }
            .buttonStyle(.luvuPress)
            .disabled(!isValid || session.isWorking)
            .opacity(isValid ? 1 : 0.58)

            Button("Not now") { dismiss() }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LuvuTheme.cocoa)
                .frame(maxWidth: .infinity, minHeight: 40)
                .buttonStyle(.luvuPress)

            Spacer(minLength: 0)
        }
        .padding(24)
        .background(LuvuTheme.ivory.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { focused = true }
    }

    private func save() {
        guard isValid, !session.isWorking else { return }
        Task {
            if await session.setNewPassword(password) {
                dismiss()
            }
        }
    }
}
