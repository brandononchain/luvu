import SwiftUI

struct PairingView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var displayName = ""
    @State private var inviteCode = ""
    @State private var generatedInvite: HouseholdInviteRow?

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 36)

                VStack(spacing: 10) {
                    Text("♡")
                        .font(.system(size: 42))
                        .foregroundStyle(LuvuTheme.dustyRose)

                    Text("Let's get you two connected.")
                        .font(.system(size: 31, weight: .medium, design: .serif))
                        .multilineTextAlignment(.center)

                    Text("Pair with your person to start sharing plans, tasks, and the little things.")
                        .font(.system(size: 15))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                TextField("Your first name", text: $displayName)
                    .luvuPairField()

                if let generatedInvite {
                    VStack(spacing: 14) {
                        Text("Your invite code")
                            .font(.system(size: 13))
                            .foregroundStyle(LuvuTheme.textSecondary)

                        Text(generatedInvite.inviteCode)
                            .font(.system(size: 28, weight: .semibold, design: .monospaced))
                            .tracking(5)
                            .foregroundStyle(LuvuTheme.cocoa)

                        ShareLink(
                            item: "Join me on luvu ♡\nInvite code: \(generatedInvite.inviteCode)"
                        ) {
                            Label("Share invite", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(LuvuTheme.cocoa)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        }

                        Text("Waiting for your person to join…")
                            .font(.system(size: 13))
                            .foregroundStyle(LuvuTheme.textSecondary)

                        Button("Check pairing") {
                            Task { try? await session.refreshHousehold() }
                        }
                        .frame(minHeight: 44)
                    }
                    .padding(20)
                    .background(.white.opacity(0.86))
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                } else {
                    VStack(spacing: 12) {
                        Button {
                            Task {
                                generatedInvite = await session.createHousehold(
                                    displayName: displayName
                                )
                            }
                        } label: {
                            HStack {
                                Image(systemName: "heart")
                                Text("Create our luvu")
                                Spacer()
                                Image(systemName: "arrow.right")
                            }
                            .padding(.horizontal, 18)
                            .frame(height: 54)
                            .background(LuvuTheme.cocoa)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .disabled(displayName.trimmingCharacters(in: .whitespaces).isEmpty)

                        HStack {
                            Rectangle().fill(LuvuTheme.oat).frame(height: 1)
                            Text("or").font(.caption).foregroundStyle(LuvuTheme.textSecondary)
                            Rectangle().fill(LuvuTheme.oat).frame(height: 1)
                        }

                        TextField("Enter their invite code", text: $inviteCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .luvuPairField()

                        Button {
                            Task {
                                await session.acceptInvite(
                                    code: inviteCode,
                                    displayName: displayName
                                )
                            }
                        } label: {
                            Text("Join my person")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(LuvuTheme.oat)
                                .foregroundStyle(LuvuTheme.cocoa)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .disabled(
                            displayName.trimmingCharacters(in: .whitespaces).isEmpty ||
                            inviteCode.trimmingCharacters(in: .whitespaces).isEmpty
                        )
                    }
                }

                Button("Sign out") {
                    Task { await session.signOut() }
                }
                .font(.system(size: 13))
                .foregroundStyle(LuvuTheme.textSecondary)
                .frame(minHeight: 44)

                Spacer(minLength: 24)
            }
            .padding(24)
        }
        .background(LuvuTheme.ivory)
        .task {
            if generatedInvite == nil {
                generatedInvite = await session.currentOrCreateInvite()
            }
        }
    }
}

private extension View {
    func luvuPairField() -> some View {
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
