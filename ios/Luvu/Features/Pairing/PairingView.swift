import SwiftUI

struct PairingView: View {
    @EnvironmentObject private var session: SessionStore

    private enum Path: Equatable {
        case start
        case join
    }

    @State private var displayName = ""
    @State private var inviteCode = ""
    @State private var generatedInvite: HouseholdInviteRow?
    @State private var path: Path?
    @FocusState private var focusedField: Field?

    private enum Field {
        case name
        case code
    }

    var body: some View {
        LuvuPage {
            VStack(spacing: 22) {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 118, height: 50)
                    .accessibilityLabel("luvu")
                    .padding(.top, 30)

                if let generatedInvite {
                    inviteFlow(generatedInvite)
                } else {
                    setupFlow
                }

                Button("Sign out") {
                    Task { await session.signOut() }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LuvuTheme.textSecondary)
                .frame(minHeight: 44)
            }
        }
        .task {
            // Recover an invite only when this account already owns an
            // unfinished household. Never create one just by opening onboarding.
            guard session.householdID != nil, generatedInvite == nil else { return }
            generatedInvite = await session.currentOrCreateInvite()
        }
        .task(id: generatedInvite?.inviteCode) {
            guard generatedInvite != nil else { return }

            while !Task.isCancelled && session.phase == .needsPairing {
                try? await Task.sleep(for: .seconds(2))
                try? await session.refreshHousehold()
            }
        }
    }

    private var setupFlow: some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text("Bring your shared life together.")
                    .font(.system(size: 31, weight: .medium, design: .serif))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .multilineTextAlignment(.center)

                Text(
                    path == nil
                        ? "One of you starts a luvu. The other joins it with one private invite code."
                        : path == .start
                            ? "Start the space you and your person will share."
                            : "Use the invite code your person sent you."
                )
                .font(.system(size: 15))
                .foregroundStyle(LuvuTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
            }

            if path == nil {
                choiceCards
            } else {
                detailsCard
            }
        }
    }

    private var choiceCards: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    path = .start
                }
            } label: {
                onboardingChoice(
                    icon: "heart",
                    title: "Start our luvu",
                    detail: "I’m setting us up and will send the invite."
                )
            }
            .buttonStyle(.luvuPress)

            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    path = .join
                }
            } label: {
                onboardingChoice(
                    icon: "link",
                    title: "Join our luvu",
                    detail: "My person already sent me an invite code."
                )
            }
            .buttonStyle(.luvuPress)
        }
    }

    private func onboardingChoice(
        icon: String,
        title: String,
        detail: String
    ) -> some View {
        LuvuCard {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(LuvuTheme.mauve)
                    .frame(width: 42, height: 42)
                    .background(LuvuTheme.oat.opacity(0.58))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LuvuTheme.mauve)
            }
        }
    }

    private var detailsCard: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("What should luvu call you?")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                TextField("First name", text: $displayName)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .focused($focusedField, equals: .name)
                    .submitLabel(path == .join ? .next : .done)
                    .onSubmit {
                        if path == .join {
                            focusedField = .code
                        } else {
                            startHousehold()
                        }
                    }
                    .luvuInput()

                if path == .join {
                    Text("Invite code")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)
                        .padding(.top, 2)

                    TextField("8-character code", text: $inviteCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .code)
                        .submitLabel(.go)
                        .onSubmit { joinHousehold() }
                        .luvuInput()

                    Button(action: joinHousehold) {
                        LuvuPrimaryButtonLabel(
                            title: "Join our luvu",
                            icon: "heart.fill",
                            loading: session.isWorking
                        )
                    }
                    .buttonStyle(.luvuPress)
                    .disabled(!joinFormIsValid || session.isWorking)
                } else {
                    Button(action: startHousehold) {
                        LuvuPrimaryButtonLabel(
                            title: "Create our luvu",
                            icon: "heart",
                            loading: session.isWorking
                        )
                    }
                    .buttonStyle(.luvuPress)
                    .disabled(cleanName.isEmpty || session.isWorking)
                }

                Button("Choose a different option") {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        path = nil
                        inviteCode = ""
                        focusedField = nil
                    }
                }
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(LuvuTheme.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 42)
            }
        }
    }

    private func inviteFlow(_ invite: HouseholdInviteRow) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text("One more person.")
                    .font(.system(size: 31, weight: .medium, design: .serif))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text("Send this private code to your person. luvu will connect automatically when they join.")
                    .font(.system(size: 15))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }

            LuvuCard(padding: 20) {
                VStack(spacing: 18) {
                    Text("Invite code")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(LuvuTheme.textSecondary)

                    Text(invite.inviteCode)
                        .font(.system(size: 30, weight: .semibold, design: .monospaced))
                        .tracking(5)
                        .foregroundStyle(LuvuTheme.cocoa)
                        .textSelection(.enabled)

                    ShareLink(
                        item: "Join me on luvu\nInvite code: \(invite.inviteCode)"
                    ) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share invite")
                            Spacer()
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.horizontal, 20)
                        .frame(height: 56)
                        .background(LuvuTheme.cocoa)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }

                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(LuvuTheme.cocoa)

                        Text("Waiting for your person…")
                            .font(.system(size: 13))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }

                    Button("Check connection") {
                        Task { try? await session.refreshHousehold() }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    private var cleanName: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var cleanCode: String {
        inviteCode
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    private var joinFormIsValid: Bool {
        !cleanName.isEmpty && cleanCode.count == 8
    }

    private func startHousehold() {
        guard !cleanName.isEmpty, !session.isWorking else { return }
        focusedField = nil

        Task {
            generatedInvite = await session.createHousehold(
                displayName: cleanName
            )
        }
    }

    private func joinHousehold() {
        guard joinFormIsValid, !session.isWorking else { return }
        focusedField = nil

        Task {
            await session.acceptInvite(
                code: cleanCode,
                displayName: cleanName
            )
        }
    }
}
