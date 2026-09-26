import SwiftUI

struct MessagesRootView: View {
    @State private var text = ""
    let onSend: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("luvu")
                .font(.system(size: 20, weight: .semibold, design: .rounded))

            Text("What are we figuring out?")
                .font(.system(size: 24, weight: .semibold, design: .rounded))

            HStack(spacing: 10) {
                TextField("Add something for us…", text: $text)
                    .font(.system(size: 16))
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                Button {
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    onSend(trimmed)
                    text = ""
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 52, height: 52)
                        .background(Color(red: 0.18, green: 0.16, blue: 0.16))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .accessibilityLabel("Add to us")
            }

            Text("Turn a thought into something you both can keep track of.")
                .font(.system(size: 13))
                .foregroundStyle(Color.secondary)
        }
        .padding(18)
        .background(Color(red: 1.00, green: 0.985, blue: 0.965))
    }
}
