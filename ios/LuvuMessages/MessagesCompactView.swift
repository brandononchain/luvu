import SwiftUI

struct MessagesCompactView: View {
    let onExpand: () -> Void

    var body: some View {
        Button(action: onExpand) {
            HStack(spacing: 10) {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 26)
                    .accessibilityLabel("luvu")

                Text("♡")
                    .foregroundStyle(Color(red: 0.867, green: 0.655, blue: 0.639))

                Text("Add to us…")
                    .font(.system(size: 15))
                    .foregroundStyle(Color(red: 0.47, green: 0.40, blue: 0.38))

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 0.361, green: 0.243, blue: 0.227))
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Color(red: 0.988, green: 0.976, blue: 0.957))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .environment(\.colorScheme, .light)
    }
}
