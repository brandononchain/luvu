import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var email = ""
    @State private var password = ""
    @State private var createAccount = false

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                Spacer(minLength: 56)

                VStack(spacing: 12) {
                    Text("luvu")
                        .font(.system(size: 54, weight: .medium, design: .rounded))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text("less managing. more us.")
                        .font(.system(size: 24, design: .serif))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text("A softer way to share life together.")
                        .font(.system(size: 15))
                        .foregroundStyle(LuvuTheme.textSecondary)
                }

                VStack(spacing: 12) {
                    AppleSignInView()

                    HStack {
                        Rectangle().fill(LuvuTheme.oat).frame(height: 1)
                        Text("or")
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
                            Text(createAccount ? "Create my luvu" : "Continue")
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.horizontal, 20)
                        .frame(height: 56)
                        .foregroundStyle(.white)
                        .background(LuvuTheme.cocoa)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .disabled(email.isEmpty || password.count < 6 || session.isWorking)

                    Button(createAccount ? "I already have an account" : "I'm new to luvu") {
                        createAccount.toggle()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .frame(minHeight: 44)
                }

                Text("Your shared life stays private to the people you intentionally pair with.")
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
        }
        .background(LuvuTheme.ivory)
    }
}

private extension View {
    func luvuField() -> some View {
        self
            .font(.system(size: 16))
            .padding(.horizontal, 16)
            .frame(height: 54)
            .background(.white.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(LuvuTheme.oat.opacity(0.7), lineWidth: 1)
            }
    }
}
