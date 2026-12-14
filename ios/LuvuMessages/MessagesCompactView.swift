import SwiftUI

/// Compact drawer: fills the drawer in brand ivory, with one obvious
/// entry point and a one-tap paste for text copied from the chat.
struct MessagesCompactView: View {
    let onExpand: () -> Void
    let onExpandWithDraft: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 24)
                    .accessibilityLabel("luvu")

                Spacer()

                Text("for the two of you")
                    .font(.system(size: 12))
                    .foregroundStyle(MessagesTheme.secondary)
            }

            Button(action: onExpand) {
                HStack(spacing: 12) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(MessagesTheme.cocoa, in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Add to us")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(MessagesTheme.cocoa)
                        Text("A plan, a task, or a question")
                            .font(.system(size: 13))
                            .foregroundStyle(MessagesTheme.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MessagesTheme.secondary)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 62)
                .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(MessagesTheme.oat.opacity(0.85), lineWidth: 1)
                }
            }
            .buttonStyle(.luvuPress)

            HStack(spacing: 10) {
                PasteButton(payloadType: String.self) { strings in
                    let text = strings.joined(separator: "\n")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !text.isEmpty else { return }
                    Task { @MainActor in onExpandWithDraft(text) }
                }
                .buttonBorderShape(.capsule)
                .labelStyle(.titleAndIcon)
                .tint(MessagesTheme.cocoa)
                .controlSize(.small)

                Text("Copied something from the chat? Paste it and luvu sorts it out.")
                    .font(.system(size: 12))
                    .foregroundStyle(MessagesTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(MessagesTheme.ivory.ignoresSafeArea())
        .environment(\.colorScheme, .light)
    }
}
