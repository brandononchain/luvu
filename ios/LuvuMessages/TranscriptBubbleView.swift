import SwiftUI
import LuvuCore

struct TranscriptBubbleView: View {
    @StateObject private var model: TranscriptBubbleModel

    let fallbackTitle: String
    let onOpen: () -> Void

    init(
        itemID: UUID,
        fallbackTitle: String,
        onOpen: @escaping () -> Void
    ) {
        _model = StateObject(
            wrappedValue: TranscriptBubbleModel(itemID: itemID)
        )
        self.fallbackTitle = fallbackTitle
        self.onOpen = onOpen
    }

    var body: some View {
        Group {
            switch model.state {
            case .loading:
                loading

            case .loaded(let item):
                content(item)

            case .error:
                fallback
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LuvuBubbleTheme.ivory)
        .task {
            await model.load()
        }
    }

    private var loading: some View {
        VStack(alignment: .leading, spacing: 10) {
            brandRow
            Text(fallbackTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)

            HStack(spacing: 7) {
                ProgressView()
                    .controlSize(.small)
                Text("updating…")
                    .font(.caption)
                    .foregroundStyle(LuvuBubbleTheme.muted)
            }
        }
    }

    private func content(_ item: TranscriptItem) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            brandRow

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(item.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuBubbleTheme.cocoa)
                    .lineLimit(2)

                Spacer(minLength: 4)

                if item.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(LuvuBubbleTheme.sage)
                }
            }

            metadata(item)

            HStack(spacing: 8) {
                if !item.isCompleted && item.kind != "remember" {
                    Button {
                        Task { await model.complete() }
                    } label: {
                        Group {
                            if model.isWorking {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Label("Done", systemImage: "checkmark")
                            }
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                    .background(LuvuBubbleTheme.cocoa)
                    .clipShape(Capsule())
                    .disabled(model.isWorking)
                }

                Button(action: onOpen) {
                    Label(
                        item.kind == "plan" ? "Open plan" : "Open",
                        systemImage: "arrow.up.right"
                    )
                    .font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                }
                .buttonStyle(.plain)
                .foregroundStyle(LuvuBubbleTheme.cocoa)
                .background(.white.opacity(0.78))
                .clipShape(Capsule())
                .overlay {
                    Capsule()
                        .stroke(LuvuBubbleTheme.oat.opacity(0.95), lineWidth: 1)
                }
            }
        }
    }

    @ViewBuilder
    private func metadata(_ item: TranscriptItem) -> some View {
        HStack(spacing: 5) {
            Text(item.kindLabel)

            if let date = item.startsAt ?? item.dueAt {
                Text("·")
                Text(date.formatted(date: .omitted, time: .shortened))
            }

            if let location = item.locationName, !location.isEmpty {
                Text("·")
                Text(location)
                    .lineLimit(1)
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(LuvuBubbleTheme.muted)
    }

    private var fallback: some View {
        VStack(alignment: .leading, spacing: 11) {
            brandRow
            Text(fallbackTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)
                .lineLimit(2)

            Button("Open in luvu", action: onOpen)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)
        }
    }

    private var brandRow: some View {
        HStack {
            Text("luvu")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(LuvuBubbleTheme.cocoa)

            Spacer()

            Text("♡")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LuvuBubbleTheme.rose)
        }
    }
}

private enum LuvuBubbleTheme {
    static let ivory = Color(red: 0.988, green: 0.976, blue: 0.957)
    static let oat = Color(red: 0.918, green: 0.875, blue: 0.831)
    static let rose = Color(red: 0.867, green: 0.655, blue: 0.639)
    static let sage = Color(red: 0.655, green: 0.698, blue: 0.608)
    static let cocoa = Color(red: 0.361, green: 0.243, blue: 0.227)
    static let muted = Color(red: 0.47, green: 0.40, blue: 0.38)
}
