import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var session: SessionStore

    private enum Mode: Equatable {
        case signIn
        case create
        case resetRequest
        case resetConfirm
    }

    @State private var email = ""
    @State private var password = ""
    @State private var resetCode = ""
    @State private var mode: Mode = .signIn
    @State private var showEmail = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case email
        case password
        case code
    }

    var body: some View {
        LuvuPage {
            VStack(spacing: 22) {
                brandHeader
                    .padding(.top, 26)
                    .luvuAppear()

                AppleSignInView()
                    .luvuAppear(delay: 0.08)

                Button {
                    withAnimation(LuvuMotion.standard) {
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

                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(showEmail ? 180 : 0))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(LuvuTheme.textSecondary)

                        Rectangle()
                            .fill(LuvuTheme.oat)
                            .frame(height: 1)
                    }
                }
                .buttonStyle(.luvuPress)
                .frame(minHeight: 34)
                .luvuAppear(delay: 0.14)

                if showEmail {
                    emailForm
                        .transition(LuvuMotion.reveal)
                }

                privacyNote
                    .padding(.top, showEmail ? 2 : 8)
                    .luvuAppear(delay: 0.2)
            }
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 10) {
            LuvuWordmark(height: 50)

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
            emailFormContent
                .animation(LuvuMotion.standard, value: mode)
        }
    }

    private var emailFormContent: some View {
        Group {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(formTitle)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text(formSubtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
                    .submitLabel(mode == .resetRequest ? .send : .next)
                    .onSubmit {
                        if mode == .resetRequest {
                            submit()
                        } else {
                            focusedField = mode == .resetConfirm ? .code : .password
                        }
                    }
                    .disabled(mode == .resetConfirm)
                    .opacity(mode == .resetConfirm ? 0.6 : 1)
                    .luvuInput()

                if mode == .resetConfirm {
                    TextField("Code from your email", text: $resetCode)
                        .textContentType(.oneTimeCode)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .code)
                        .luvuInput()
                }

                if mode != .resetRequest {
                    SecureField(mode == .resetConfirm ? "New password" : "Password", text: $password)
                        .textContentType(mode == .signIn ? .password : .newPassword)
                        .focused($focusedField, equals: .password)
                        .submitLabel(.go)
                        .onSubmit { submit() }
                        .luvuInput()
                }

                if mode == .create || mode == .resetConfirm {
                    Text("Use at least 6 characters.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: submit) {
                    LuvuPrimaryButtonLabel(
                        title: primaryTitle,
                        loading: session.isWorking
                    )
                }
                .buttonStyle(.luvuPress)
                .disabled(!formIsValid || session.isWorking)
                .opacity(formIsValid ? 1 : 0.58)

                if mode == .signIn {
                    secondaryButton("Forgot password?") {
                        password = ""
                        mode = .resetRequest
                    }
                }

                switch mode {
                case .signIn:
                    secondaryButton("New to luvu? Create an account") { mode = .create }
                case .create:
                    secondaryButton("Already have an account? Sign in") { mode = .signIn }
                case .resetRequest:
                    secondaryButton("Back to sign in") { mode = .signIn }
                case .resetConfirm:
                    secondaryButton("Send a new code") {
                        resetCode = ""
                        mode = .resetRequest
                    }
                    secondaryButton("Back to sign in") {
                        resetCode = ""
                        password = ""
                        mode = .signIn
                    }
                }
            }
        }
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(LuvuMotion.standard) { action() }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LuvuTheme.cocoa)
                .frame(maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(.luvuPress)
    }

    private var formTitle: String {
        switch mode {
        case .signIn: "Welcome back"
        case .create: "Create your account"
        case .resetRequest: "Reset your password"
        case .resetConfirm: "Check your email"
        }
    }

    private var formSubtitle: String {
        switch mode {
        case .signIn: "Sign in to get back to your shared luvu."
        case .create: "You’ll connect with your person in the next step."
        case .resetRequest: "We’ll email you a code to set a new password."
        case .resetConfirm: "Enter the code we sent and choose a new password."
        }
    }

    private var primaryTitle: String {
        switch mode {
        case .signIn: "Sign in"
        case .create: "Create account"
        case .resetRequest: "Email me a code"
        case .resetConfirm: "Set new password"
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

    private var cleanEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var formIsValid: Bool {
        let emailOK = cleanEmail.contains("@") && cleanEmail.contains(".")
        switch mode {
        case .signIn, .create:
            return emailOK && password.count >= 6
        case .resetRequest:
            return emailOK
        case .resetConfirm:
            return emailOK && resetCode.filter(\.isNumber).count >= 6 && password.count >= 6
        }
    }

    private func submit() {
        guard formIsValid, !session.isWorking else { return }
        focusedField = nil

        Task {
            switch mode {
            case .signIn:
                await session.signIn(email: cleanEmail, password: password)
            case .create:
                if await session.signUp(email: cleanEmail, password: password) == .alreadyRegistered {
                    withAnimation(LuvuMotion.standard) { mode = .signIn }
                }
            case .resetRequest:
                if await session.sendPasswordReset(email: cleanEmail) {
                    withAnimation(LuvuMotion.standard) { mode = .resetConfirm }
                    focusedField = .code
                }
            case .resetConfirm:
                await session.resetPassword(
                    email: cleanEmail,
                    code: resetCode.filter(\.isNumber),
                    newPassword: password
                )
            }
        }
    }
}
