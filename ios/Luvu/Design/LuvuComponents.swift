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

// MARK: - Brand

struct LuvuWordmark: View {
    var height: CGFloat = 40

    var body: some View {
        Image("BrandWordmark")
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel("luvu")
    }
}

// MARK: - Motion

@MainActor
enum LuvuMotion {
    /// Default UI spring: quick, soft settle.
    static let standard = Animation.spring(response: 0.36, dampingFraction: 0.86)
    /// Small state flips (toggles, chevrons, inline reveals).
    static let quick = Animation.spring(response: 0.26, dampingFraction: 0.9)
    /// Screen-level changes (auth → pairing → home).
    static let screen = Animation.spring(response: 0.5, dampingFraction: 0.9)

    static let reveal = AnyTransition.asymmetric(
        insertion: .opacity.combined(with: .move(edge: .top)).combined(with: .scale(scale: 0.98, anchor: .top)),
        removal: .opacity
    )

    static let screenChange = AnyTransition.asymmetric(
        insertion: .opacity.combined(with: .offset(y: 14)),
        removal: .opacity
    )
}

/// Soft press feedback for every tappable luvu surface.
struct LuvuPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !reduceMotion && isEnabled ? 0.97 : 1)
            .opacity(configuration.isPressed && isEnabled ? 0.86 : 1)
            .animation(LuvuMotion.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == LuvuPressStyle {
    static var luvuPress: LuvuPressStyle { LuvuPressStyle() }
}

/// Fades and lifts content in on first appearance.
struct LuvuAppear: ViewModifier {
    var delay: Double = 0
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 10)
            .onAppear {
                withAnimation(LuvuMotion.standard.delay(delay)) { shown = true }
            }
    }
}

extension View {
    func luvuAppear(delay: Double = 0) -> some View {
        modifier(LuvuAppear(delay: delay))
    }
}
