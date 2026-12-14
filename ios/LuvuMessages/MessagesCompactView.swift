import SwiftUI

struct MessagesCompactView: View {
    let onExpand: () -> Void

    var body: some View {
        Button(action: onExpand) {
            HStack(spacing: 10) {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58, height: 25)
                    .accessibilityLabel("luvu")

                Rectangle()
                    .fill(Color(red: 0.867, green: 0.655, blue: 0.639))
                    .frame(width: 1, height: 22)

                Text("Add to us")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color(red: 0.361, green: 0.243, blue: 0.227))

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 0.361, green: 0.243, blue: 0.227))
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Color(red: 0.988, green: 0.976, blue: 0.957))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color(red: 0.918, green: 0.875, blue: 0.831).opacity(0.8), lineWidth: 1)
            }
        }
        .buttonStyle(.luvuPress)
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .environment(\.colorScheme, .light)
    }
}
