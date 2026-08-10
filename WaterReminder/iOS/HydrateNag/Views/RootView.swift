import SwiftUI
import WaterKit

struct RootView: View {
    @Binding var settings: HydrationSettings

    var body: some View {
        TabView {
            HomeView(settings: $settings)
                .tabItem { Label("Today", systemImage: "drop.fill") }

            HistoryView()
                .tabItem { Label("History", systemImage: "chart.bar.fill") }

            SettingsView(settings: $settings)
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .tint(.cyan)
    }
}
