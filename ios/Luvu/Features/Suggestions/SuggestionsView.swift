import SwiftUI
import LuvuCore

struct SuggestionsView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("A gentler next step")
                        .font(.system(size: 32, weight: .medium, design: .serif))

                    Text("luvu can surface useful open loops and timing suggestions, but never acts for you without confirmation.")
                        .foregroundStyle(LuvuTheme.textSecondary)

                    if session.items.filter({ $0.kind == .ask && $0.status == .active }).isEmpty {
                        Text("Nothing needs your attention right now.")
                            .padding(18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(LuvuTheme.sage.opacity(0.22))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    } else {
                        ForEach(session.items.filter { $0.kind == .ask && $0.status == .active }) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.title).font(.headline)
                                Text("Open loop from your shared life")
                                    .font(.caption)
                                    .foregroundStyle(LuvuTheme.textSecondary)
                            }
                            .padding(16)
                            .background(.white.opacity(0.9))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                    }
                }
                .padding(20)
            }
            .background(LuvuTheme.ivory)
            .navigationTitle("Next")
        }
    }
}
