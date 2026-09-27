import SwiftUI

struct PairingView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var displayName = ""
    @State private var inviteCode = ""
    @State private var generatedInvite: HouseholdInviteRow?
    @State private var joining = false

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Spacer(minLength: 28)

                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 132, height: 58)
                    .accessibilityHidden(true)

                VStack(spacing: 8) {
                    Text(generatedInvite == nil ? "Connect with your person." : "Send this to your person.")
                        .font(.system(size: 31, weight: .medium, design: .serif))
                        .foregroundStyle(LuvuTheme.cocoa)
                        .multilineTextAlignment(.center)

                    Text(
                        generatedInvite == nil
                            ? "One of you starts the shared luvu. The other joins with the invite code."
                            : "They open luvu, choose “I have an invite code,” and enter the code below."
                    )
                    .font(.system(size: 15))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4)
                }

                if let generatedInvite {
                    inviteCard(generatedInvite)
                } else {
                    setupCard
                }

                Button("Sign out") {
                    Task { await session.signOut() }
                }
                .font(.system(size: 13))
                .foregroundStyle(LuvuTheme.textSecondary)
                .frame(minHeight: 44)

                Spacer(minLength: 24)
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(LuvuTheme.ivory.ignoresSafeArea())
        .task {
            if generatedInvite == nil {
                generatedInvite = await session.currentOrCreateInvite()
            }
        }
        .task(id: generatedInvite?.inviteCode) {
            guard generatedInvite != nil else { return }

            while !Task.isCancelled && session.phase == .needsPairing {
                try? await Task.sleep(for: .seconds(2))
                try? await session.refreshHousehold()
            }
        }
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("What should luvu call you?")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LuvuTheme.cocoa)

            TextField("First name", text: $displayName)
                .textContentType(.givenName)
                .textInputAutocapitalization(.words)
                .luvuPairField()

            if joining {
                Text("Invite code")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .padding(.top, 4)

                TextField("8-character code", text: $inviteCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .luvuPairField()

                Button {
                    Task {
                        await session.acceptInvite(
                            code: inviteCode.trimmingCharacters(in: .whitespacesAndNewlines),
                            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                    }
                } label: {
                    actionLabel("Join our luvu", icon: "heart.fill")
                }
                .disabled(
                    displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    session.isWorking
                )

                Button("I’m starting our luvu instead") {
                    joining = false
                    inviteCode = ""
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(LuvuTheme.cocoa)
                .frame(maxWidth: .infinity, minHeight: 44)

            } else {
                Button {
                    Task {
                        generatedInvite = await session.createHousehold(
                            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                    }
                } label: {
                    actionLabel("Start our luvu", icon: "heart")
                }
                .disabled(
                    displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    session.isWorking
                )

                Button {
                    joining = true
                } label: {
                    HStack {
                        Text("I have an invite code")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .padding(.horizontal, 18)
                    .frame(height: 54)
                    .foregroundStyle(LuvuTheme.cocoa)
                    .background(LuvuTheme.oat.opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
        .padding(18)
        .background(.white.opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func inviteCard(_ invite: HouseholdInviteRow) -> some View {
        VStack(spacing: 16) {
            Text("Your invite code")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LuvuTheme.textSecondary)

            Text(invite.inviteCode)
                .font(.system(size: 29, weight: .semibold, design: .monospaced))
                .tracking(5)
                .foregroundStyle(LuvuTheme.cocoa)
                .textSelection(.enabled)

            ShareLink(
                item: "Join our luvu\nInvite code: \(invite.inviteCode)"
            ) {
                Label("Share invite", systemImage: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(LuvuTheme.cocoa)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(LuvuTheme.cocoa)
                Text("Waiting for your person to join…")
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)
            }
            .padding(.top, 2)
        }
        .padding(20)
        .background(.white.opacity(0.86))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func actionLabel(_ title: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
            Text(title)
            Spacer()
            if session.isWorking {
                ProgressView().tint(.white)
            } else {
                Image(systemName: "arrow.right")
            }
        }
        .font(.system(size: 16, weight: .semibold))
        .padding(.horizontal, 18)
        .frame(height: 56)
        .background(LuvuTheme.cocoa)
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private extension View {
    func luvuPairField() -> some View {
        self
            .font(.system(size: 16))
            .foregroundStyle(LuvuTheme.cocoa)
            .padding(.horizontal, 16)
            .frame(height: 56)
            .background(.white.opacity(0.96))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(LuvuTheme.oat.opacity(0.9), lineWidth: 1)
            }
    }
}
