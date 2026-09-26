import SwiftUI

struct SharedLifeTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Us", systemImage: "heart") }

            PlansView()
                .tabItem { Label("Plans", systemImage: "calendar") }

            MomentsView()
                .tabItem { Label("Moments", systemImage: "photo.on.rectangle") }

            MemoriesView()
                .tabItem { Label("Memories", systemImage: "sparkles") }

            MoreView()
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(LuvuTheme.dustyRose)
    }
}
