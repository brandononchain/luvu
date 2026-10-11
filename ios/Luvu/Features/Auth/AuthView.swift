import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var session: SessionStore

    private enum Mode: Equatable {
        case signIn
        case create
    }

    @State private var email = ""
    @State private var password = ""
    @State private var mode: Mode = .signIn
    @FocusState private var focusedField: Field?

    private enum Field {
        case email
        case password
    }

    var body: some View {
        LuvuPage {
            VStack(spacing: 24) {
                brandHeader
                    .padding(.top, 34)

                LuvuCard(padding: 18) {
                    VStack(spacing: 14) {
                        AppleSignInView()

                        divider

                        TextField("Email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .email)
                            .submitLabel(.next)
                            .onSubmit { focusedField = .password }
                            .luvuInput()

                        SecureField("Password", text: $password)
                            .textContentType(mode == .create ? .newPassword : .password)
                            .focused($focusedField, equals: .password)
                            .submitLabel(.go)
                            .onSubmit { submitEmail() }
                            .luvuInput()

                        Button(action: submitEmail) {
                            LuvuPrimaryButtonLabel(
                                title: mode == .create ? "Create account" : "Sign in",
                                loading: session.isWorking
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(!emailFormIsValid || session.isWorking)

                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                mode = mode == .create ? .signIn : .create
                            }
                        } label: {
                            Text(
                                mode == .create
                                    ? "Already have an account? Sign in"
                                    : "New to luvu? Create an account"
                            )
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("Private by default. Nothing is shared outside the luvu you intentionally create with your person.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
            }
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 10) {
            Image("BrandWordmark")
                .resizable()
                .scaledToFit()
                .frame(width: 138, height: 58)
                .accessibilityLabel("luvu")

            Text("less managing. more us.")
                .font(.system(size: 30, weight: .medium, design: .serif))
                .foregroundStyle(LuvuTheme.cocoa)
                .multilineTextAlignment(.center)

            Text("A softer way to share life together.")
                .font(.system(size: 15))
                .foregroundStyle(LuvuTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(LuvuTheme.oat)
                .frame(height: 1)

            Text("or continue with email")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(LuvuTheme.textSecondary)
                .fixedSize()

            Rectangle()
                .fill(LuvuTheme.oat)
                .frame(height: 1)
        }
    }

    private var emailFormIsValid: Bool {
        email.contains("@") && password.count >= 6
    }

    private func submitEmail() {
        guard emailFormIsValid, !session.isWorking else { return }
        focusedField = nil

        Task {
            if mode == .create {
                await session.signUp(
                    email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                    password: password
                )
            } else {
                await session.signIn(
                    email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                    password: password
                )
            }
        }
    }
}
