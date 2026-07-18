import SwiftUI
import SwiftData

/// Top-level tab bar. Roll Call is single-user, so there is no login/role: just
/// the three things you do — manage groups, review history, and settings.
struct RootView: View {
    var body: some View {
        TabView {
            GroupListView()
                .tabItem { Label("Groups", systemImage: "person.3.fill") }

            HistoryView()
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(PreviewData.container)
}
