import SwiftUI
import UIKit
import LuvuCore

struct TranscriptBubbleView: View {
    @StateObject private var model: TranscriptBubbleModel
    @State private var editingTitle = false
    @State private var draftTitle = ""

    let fallbackTitle: String
    let onOpen: (UUID?) -> Void
    let onExpandEdit: (String) -> Void

    init(
        itemID: UUID,
        fallbackTitle: String,
        onOpen: @escaping (UUID?) -> Void,
        onExpandEdit: @escaping (String) -> Void
    ) {
        _model = StateObject(
            wrappedValue: TranscriptBubbleModel(itemID: itemID)
        )
        self.fallbackTitle = fallbackTitle
        self.onOpen = onOpen
        self.onExpandEdit = onExpandEdit
    }

    var body: some View {
        Group {
            switch model.state {
            case .loading:
                loading

            case .loaded(let snapshot):
                bubble(snapshot)

            case .error:
                fallback
            }
        }
        .padding(14)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
        .background(LuvuBubbleTheme.ivory)
        .task {
            await model.runLiveRefresh()
        }
    }

    private var loading: some View {
        VStack(alignment: .leading, spacing: 10) {
            brandRow(timingText: nil)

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

    @ViewBuilder
    private func bubble(_ snapshot: TranscriptSnapshot) -> some View {
        let item = snapshot.item

        VStack(alignment: .leading, spacing: 10) {
            brandRow(
                timingText: timingText(snapshot)
            )

            titleRow(item)

            metadata(item)

            switch item.kind {
            case "ask":
                askContent(snapshot)

            case "plan":
                planContent(snapshot)

            case "remember":
                rememberContent(item)

            default:
                standardContent(snapshot)
            }
        }
    }

    private func titleRow(_ item: TranscriptItem) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(item.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)
                .lineLimit(2)

            Spacer(minLength: 4)

            if item.isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(LuvuBubbleTheme.sage)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.28), value: item.isCompleted)
    }

    @ViewBuilder
    private func askContent(_ snapshot: TranscriptSnapshot) -> some View {
        let item = snapshot.item

        if let response = item.responseText {
            HStack(spacing: 7) {
                Image(systemName: "checkmark.message.fill")
                    .foregroundStyle(LuvuBubbleTheme.sage)

                Text(response)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LuvuBubbleTheme.cocoa)

                Spacer()

                Button("Open") {
                    onOpen(item.planID)
                }
                .bubbleSecondaryButton()
            }
        } else {
            HStack(spacing: 7) {
                answerButton("Yes", answer: .yes)
                answerButton("No", answer: .no)
                answerButton("Later", answer: .later)
            }
        }
    }

    @ViewBuilder
    private func planContent(_ snapshot: TranscriptSnapshot) -> some View {
        if let progress = snapshot.planProgress {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(
                        progress.total == 0
                            ? "Ready to plan"
                            : "\(progress.completed) of \(progress.total) done"
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(LuvuBubbleTheme.cocoa)

                    Spacer()

                    if progress.total > 0 {
                        Text("\(Int(progress.fraction * 100))%")
                            .font(.system(size: 11))
                            .foregroundStyle(LuvuBubbleTheme.muted)
                    }
                }

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(LuvuBubbleTheme.oat.opacity(0.6))

                        Capsule()
                            .fill(LuvuBubbleTheme.rose)
                            .frame(
                                width: proxy.size.width * progress.fraction
                            )
                    }
                }
                .frame(height: 6)

                if let next = progress.nextTitle {
                    Text("Next: \(next)")
                        .font(.system(size: 12))
                        .foregroundStyle(LuvuBubbleTheme.muted)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    Button("Edit") {
                        onExpandEdit(snapshot.item.title)
                    }
                    .bubbleSecondaryButton()

                    Button("Open plan") {
                        onOpen(snapshot.item.planID)
                    }
                    .bubblePrimaryButton()
                }
            }
        } else {
            HStack(spacing: 8) {
                Button("Edit") {
                    onExpandEdit(snapshot.item.title)
                }
                .bubbleSecondaryButton()

                Button("Open plan") {
                    onOpen(snapshot.item.planID)
                }
                .bubblePrimaryButton()
            }
        }
    }

    private func rememberContent(_ item: TranscriptItem) -> some View {
        HStack(spacing: 8) {
            Label("Remembered", systemImage: "heart.fill")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(LuvuBubbleTheme.mauve)

            Spacer()

            Button("Open") {
                onOpen(item.planID)
            }
            .bubbleSecondaryButton()
        }
    }

    private func standardContent(_ snapshot: TranscriptSnapshot) -> some View {
        HStack(spacing: 8) {
            if !snapshot.item.isCompleted {
                Button {
                    Task {
                        if await model.complete() {
                            successHaptic()
                        } else {
                            errorHaptic()
                        }
                    }
                } label: {
                    Group {
                        if model.isWorking {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Label("Done", systemImage: "checkmark")
                        }
                    }
                }
                .bubblePrimaryButton()
                .disabled(model.isWorking)
            }

            Button {
                onExpandEdit(snapshot.item.title)
            } label: {
                Image(systemName: "pencil")
            }
            .bubbleIconButton()
            .accessibilityLabel("Edit")

            Button("Open") {
                onOpen(snapshot.item.planID)
            }
            .bubbleSecondaryButton()
        }
    }

    private func answerButton(
        _ label: String,
        answer: AskAnswer
    ) -> some View {
        Button(label) {
            Task {
                if await model.respond(answer) {
                    successHaptic()
                } else {
                    errorHaptic()
                }
            }
        }
        .font(.system(size: 12, weight: .semibold))
        .frame(maxWidth: .infinity)
        .frame(height: 32)
        .foregroundStyle(LuvuBubbleTheme.cocoa)
        .background(
            answer == .yes
                ? LuvuBubbleTheme.sage.opacity(0.28)
                : .white.opacity(0.8)
        )
        .clipShape(Capsule())
        .overlay {
            Capsule()
                .stroke(
                    LuvuBubbleTheme.oat.opacity(0.95),
                    lineWidth: 1
                )
        }
        .disabled(model.isWorking)
    }

    @ViewBuilder
    private func metadata(_ item: TranscriptItem) -> some View {
        HStack(spacing: 5) {
            Text(item.kindLabel)

            if let date = item.startsAt ?? item.dueAt {
                Text("·")
                Text(
                    date.formatted(
                        date: .omitted,
                        time: .shortened
                    )
                )
            }

            if let location = item.locationName,
               !location.isEmpty {
                Text("·")
                Text(location)
                    .lineLimit(1)
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(LuvuBubbleTheme.muted)
    }

    private func brandRow(
        timingText: String?
    ) -> some View {
        HStack(spacing: 8) {
            Text("♥")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.rose)

            Text("luvu")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(LuvuBubbleTheme.cocoa)

            Spacer()

            if let timingText {
                Label(
                    timingText,
                    systemImage: "car.fill"
                )
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)
                .padding(.horizontal, 8)
                .frame(height: 25)
                .background(
                    LuvuBubbleTheme.sage.opacity(0.24)
                )
                .clipShape(Capsule())
            }
        }
    }

    private func timingText(
        _ snapshot: TranscriptSnapshot
    ) -> String? {
        guard let minutes = snapshot.minutesUntilLeave else {
            return nil
        }

        if minutes > 60 {
            return nil
        } else if minutes > 1 {
            return "Leave in \(minutes) min"
        } else if minutes >= 0 {
            return "Leave now"
        } else if minutes > -15 {
            return "Time to go"
        } else {
            return nil
        }
    }

    private var fallback: some View {
        VStack(alignment: .leading, spacing: 11) {
            brandRow(timingText: nil)

            Text(fallbackTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)
                .lineLimit(2)

            Button("Open in luvu") {
                onOpen(nil)
            }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LuvuBubbleTheme.cocoa)
        }
    }

    private func successHaptic() {
        UINotificationFeedbackGenerator()
            .notificationOccurred(.success)
    }

    private func errorHaptic() {
        UINotificationFeedbackGenerator()
            .notificationOccurred(.error)
    }
}

private extension View {
    func bubblePrimaryButton() -> some View {
        self
            .font(.system(size: 12, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .foregroundStyle(.white)
            .background(LuvuBubbleTheme.cocoa)
            .clipShape(Capsule())
    }

    func bubbleSecondaryButton() -> some View {
        self
            .font(.system(size: 12, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .foregroundStyle(LuvuBubbleTheme.cocoa)
            .background(.white.opacity(0.8))
            .clipShape(Capsule())
            .overlay {
                Capsule()
                    .stroke(
                        LuvuBubbleTheme.oat.opacity(0.95),
                        lineWidth: 1
                    )
            }
    }

    func bubbleIconButton() -> some View {
        self
            .font(.system(size: 12, weight: .semibold))
            .frame(width: 34, height: 32)
            .foregroundStyle(LuvuBubbleTheme.cocoa)
            .background(.white.opacity(0.8))
            .clipShape(Capsule())
            .overlay {
                Capsule()
                    .stroke(
                        LuvuBubbleTheme.oat.opacity(0.95),
                        lineWidth: 1
                    )
            }
    }
}

private enum LuvuBubbleTheme {
    static let ivory = Color(
        red: 0.988,
        green: 0.976,
        blue: 0.957
    )
    static let oat = Color(
        red: 0.918,
        green: 0.875,
        blue: 0.831
    )
    static let rose = Color(
        red: 0.867,
        green: 0.655,
        blue: 0.639
    )
    static let mauve = Color(
        red: 0.718,
        green: 0.565,
        blue: 0.561
    )
    static let sage = Color(
        red: 0.655,
        green: 0.698,
        blue: 0.608
    )
    static let cocoa = Color(
        red: 0.361,
        green: 0.243,
        blue: 0.227
    )
    static let muted = Color(
        red: 0.47,
        green: 0.40,
        blue: 0.38
    )
}
