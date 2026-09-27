import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var email = ""
    @State private var password = ""
    @State private var createAccount = false

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                Spacer(minLength: 44)

                VStack(spacing: 10) {
                    Image("BrandWordmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 150, height: 66)
                        .accessibilityHidden(true)

                    Text("less managing. more us.")
                        .font(.system(size: 27, weight: .medium, design: .serif))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text("A softer way to share life together.")
                        .font(.system(size: 15))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }
                .padding(.bottom, 8)

                VStack(spacing: 13) {
                    AppleSignInView()

                    HStack(spacing: 12) {
                        Rectangle().fill(LuvuTheme.oat).frame(height: 1)
                        Text("or use email")
                            .font(.caption)
                            .foregroundStyle(LuvuTheme.textSecondary)
                        Rectangle().fill(LuvuTheme.oat).frame(height: 1)
                    }

                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .luvuField()

                    SecureField("Password", text: $password)
                        .textContentType(createAccount ? .newPassword : .password)
                        .luvuField()

                    Button {
                        Task {
                            if createAccount {
                                await session.signUp(email: email, password: password)
                            } else {
                                await session.signIn(email: email, password: password)
                            }
                        }
                    } label: {
                        HStack {
                            if session.isWorking {
                                ProgressView().tint(.white)
                            }
                            Text(createAccount ? "Create account" : "Sign in")
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.horizontal, 20)
                        .frame(height: 56)
                        .foregroundStyle(.white)
                        .background(LuvuTheme.cocoa)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .disabled(email.isEmpty || password.count < 6 || session.isWorking)

                    Button(createAccount ? "Already have an account? Sign in" : "New to luvu? Create an account") {
                        createAccount.toggle()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .frame(minHeight: 44)
                }

                Text("Only you and the person you intentionally pair with can access your shared luvu.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(LuvuTheme.ivory.ignoresSafeArea())
    }
}

private extension View {
    func luvuField() -> some View {
        self
            .font(.system(size: 16))
            .foregroundStyle(LuvuTheme.cocoa)
            .padding(.horizontal, 16)
            .frame(height: 56)
            .background(.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(LuvuTheme.oat.opacity(0.85), lineWidth: 1)
            }
    }
}
