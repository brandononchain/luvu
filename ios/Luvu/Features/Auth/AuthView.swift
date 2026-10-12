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
    @State private var showEmail = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case email
        case password
    }

    var body: some View {
        LuvuPage {
            VStack(spacing: 22) {
                brandHeader
                    .padding(.top, 26)

                AppleSignInView()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showEmail.toggle()
                        if !showEmail { focusedField = nil }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Rectangle()
                            .fill(LuvuTheme.oat)
                            .frame(height: 1)

                        Text(showEmail ? "hide email sign in" : "use email instead")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(LuvuTheme.textSecondary)

                        Image(systemName: showEmail ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(LuvuTheme.textSecondary)

                        Rectangle()
                            .fill(LuvuTheme.oat)
                            .frame(height: 1)
                    }
                }
                .buttonStyle(.plain)
                .frame(minHeight: 34)

                if showEmail {
                    emailForm
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                privacyNote
                    .padding(.top, showEmail ? 2 : 8)
            }
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 10) {
            Image("BrandWordmark")
                .resizable()
                .scaledToFit()
                .frame(width: 132, height: 54)
                .accessibilityLabel("luvu")

            Text("less managing. more us.")
                .font(.system(size: 31, weight: .medium, design: .serif))
                .foregroundStyle(LuvuTheme.cocoa)
                .multilineTextAlignment(.center)

            Text("Plans, little details, and the things you both mean to remember — together.")
                .font(.system(size: 15))
                .foregroundStyle(LuvuTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
        }
    }

    private var emailForm: some View {
        LuvuCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(mode == .create ? "Create your account" : "Welcome back")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text(
                        mode == .create
                            ? "You’ll connect with your person in the next step."
                            : "Sign in to get back to your shared luvu."
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)
                }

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

                if mode == .create {
                    Text("Use at least 6 characters.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: submitEmail) {
                    LuvuPrimaryButtonLabel(
                        title: mode == .create ? "Create account" : "Sign in",
                        loading: session.isWorking
                    )
                }
                .buttonStyle(.plain)
                .disabled(!emailFormIsValid || session.isWorking)
                .opacity(emailFormIsValid ? 1 : 0.58)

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
    }

    private var privacyNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LuvuTheme.mauve)
                .padding(.top, 2)

            Text("Private by default. luvu only shares what you intentionally add with the person you pair with.")
                .font(.system(size: 12.5))
                .foregroundStyle(LuvuTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
    }

    private var emailFormIsValid: Bool {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanEmail.contains("@") && cleanEmail.contains(".") && password.count >= 6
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
