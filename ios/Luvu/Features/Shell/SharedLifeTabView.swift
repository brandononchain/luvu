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

            SuggestionsView()
                .tabItem { Label("Next", systemImage: "wand.and.stars") }
        }
        .tint(LuvuTheme.dustyRose)
    }
}
