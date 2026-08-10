import SwiftUI
import WidgetKit
import WaterKit

struct WatchHomeView: View {
    @Binding var settings: HydrationSettings

    var body: some View {
        TabView {
            WatchTodayView(settings: $settings)
            WatchSettingsView(settings: $settings)
        }
        .tabViewStyle(.page)
    }
}

private struct WatchTodayView: View {
    @Environment(HydrationStore.self) private var store
    @Binding var settings: HydrationSettings

    private var todayTotal: Int { store.todayTotalML() }
    private var progress: Double {
        settings.dailyGoalML > 0 ? Double(todayTotal) / Double(settings.dailyGoalML) : 0
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    ProgressRing(progress: progress, lineWidth: 12)
                        .frame(width: 120, height: 120)
                    VStack {
                        Text(todayTotal.mlDisplay)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                        Text("/ \(settings.dailyGoalML.mlDisplay)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 8)

                Button {
                    logDrink(amountML: settings.cupSizeML)
                } label: {
                    Label("Log \(settings.cupSizeML.mlDisplay)", systemImage: "drop.fill")
                }
                .tint(.cyan)

                Button {
                    logDrink(amountML: settings.cupSizeML * 2)
                } label: {
                    Label("Log \((settings.cupSizeML * 2).mlDisplay)", systemImage: "drop.fill")
                }
                .tint(.blue)
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("HydrateNag")
    }

    private func logDrink(amountML: Int) {
        let entry = store.log(amountML: amountML, source: "watchOS-app")
        NagScheduler.shared.playDrinkHaptic()
        WatchConnectivityBridge.shared.sendEntry(id: entry.id, date: entry.date, amountML: entry.amountML, source: entry.source)
        WidgetCenter.shared.reloadAllTimelines()
        Task {
            await NagScheduler.shared.handleWaterLogged(settings: settings, todayTotalML: store.todayTotalML())
        }
    }
}
