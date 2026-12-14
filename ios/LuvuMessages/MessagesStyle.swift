import SwiftUI

/// Motion + press feedback for the Messages extension (mirrors the app's LuvuMotion).
@MainActor
enum MessagesMotion {
    static let standard = Animation.spring(response: 0.36, dampingFraction: 0.86)
    static let quick = Animation.spring(response: 0.26, dampingFraction: 0.9)

    static let swap = AnyTransition.asymmetric(
        insertion: .opacity.combined(with: .offset(y: 8)),
        removal: .opacity
    )
}

struct MessagesPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !reduceMotion && isEnabled ? 0.97 : 1)
            .opacity(configuration.isPressed && isEnabled ? 0.86 : 1)
            .animation(MessagesMotion.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == MessagesPressStyle {
    static var luvuPress: MessagesPressStyle { MessagesPressStyle() }
}

// MARK: - Theme

enum MessagesTheme {
    static let ivory = Color(red: 0.988, green: 0.976, blue: 0.957)
    static let oat = Color(red: 0.918, green: 0.875, blue: 0.831)
    static let rose = Color(red: 0.867, green: 0.655, blue: 0.639)
    static let mauve = Color(red: 0.718, green: 0.565, blue: 0.561)
    static let sage = Color(red: 0.655, green: 0.698, blue: 0.608)
    static let cocoa = Color(red: 0.361, green: 0.243, blue: 0.227)
    static let secondary = cocoa.opacity(0.62)
}

// MARK: - Components

/// Full-width cocoa button label with white text (never inherits tint).
struct MessagesPrimaryLabel: View {
    let title: String
    var icon: String? = "arrow.right"
    var loading = false

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
            Spacer(minLength: 0)
            if loading {
                ProgressView().tint(.white)
            } else if let icon {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(MessagesTheme.cocoa, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct MessagesSecondaryLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(MessagesTheme.cocoa)
            .frame(maxWidth: .infinity, minHeight: 44)
    }
}

struct MessagesCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(MessagesTheme.oat.opacity(0.85), lineWidth: 1)
            }
            .shadow(color: MessagesTheme.cocoa.opacity(0.04), radius: 10, y: 4)
    }
}

struct MessagesKindChip: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 10.5, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(MessagesTheme.cocoa.opacity(0.75))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(MessagesTheme.rose.opacity(0.22), in: Capsule())
    }
}
