import SwiftUI

struct LuvuPage<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 36)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(LuvuTheme.ivory.ignoresSafeArea())
    }
}

struct LuvuCard<Content: View>: View {
    private let content: Content
    private let padding: CGFloat

    init(padding: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LuvuTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(LuvuTheme.oat.opacity(0.72), lineWidth: 1)
            }
            .shadow(color: LuvuTheme.cocoa.opacity(0.035), radius: 16, y: 6)
    }
}

struct LuvuSectionHeader: View {
    let title: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 24, weight: .medium, design: .serif))
                .foregroundStyle(LuvuTheme.cocoa)

            if let detail {
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)
            }
        }
    }
}

struct LuvuEmptyState: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(LuvuTheme.mauve)

                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(LuvuTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct LuvuPrimaryButtonLabel: View {
    let title: String
    var icon: String = "arrow.right"
    var loading = false

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
            Spacer()
            if loading {
                ProgressView().tint(.white)
            } else {
                Image(systemName: icon)
            }
        }
        .font(.system(size: 16, weight: .semibold))
        .padding(.horizontal, 20)
        .frame(height: 56)
        .foregroundStyle(.white)
        .background(LuvuTheme.cocoa)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct LuvuSecondaryButtonLabel: View {
    let title: String
    var icon: String = "arrow.right"

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
            Spacer()
            Image(systemName: icon)
        }
        .font(.system(size: 16, weight: .semibold))
        .padding(.horizontal, 18)
        .frame(height: 54)
        .foregroundStyle(LuvuTheme.cocoa)
        .background(LuvuTheme.oat.opacity(0.58))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension View {
    func luvuInput() -> some View {
        self
            .font(.system(size: 16))
            .foregroundStyle(LuvuTheme.cocoa)
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color.white.opacity(0.96))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(LuvuTheme.oat.opacity(0.9), lineWidth: 1)
            }
    }
}
