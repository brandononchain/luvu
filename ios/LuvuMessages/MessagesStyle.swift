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
