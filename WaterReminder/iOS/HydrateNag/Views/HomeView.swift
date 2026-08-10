import SwiftUI
import WidgetKit
import WaterKit

struct HomeView: View {
    @Environment(HydrationStore.self) private var store
    @Binding var settings: HydrationSettings

    private var todayTotal: Int { store.todayTotalML() }
    private var progress: Double {
        settings.dailyGoalML > 0 ? Double(todayTotal) / Double(settings.dailyGoalML) : 0
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                ZStack {
                    ProgressRing(progress: progress, lineWidth: 22)
                        .frame(width: 260, height: 260)

                    VStack(spacing: 6) {
                        Text(todayTotal.mlDisplay)
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                        Text("of \(settings.dailyGoalML.mlDisplay) goal")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if progress >= 1 {
                            Label("Goal hit today", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.green)
                        }
                    }
                }
                .padding(.top, 24)

                QuickAddButtons(cupSizeML: settings.cupSizeML) { amount in
                    logDrink(amountML: amount)
                }

                if let last = store.entries.first {
                    Text("Last logged \(last.date.formatted(date: .omitted, time: .shortened))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("HydrateNag")
        }
    }

    private func logDrink(amountML: Int) {
        let entry = store.log(amountML: amountML, source: "iOS-app")
        NagScheduler.shared.playDrinkHaptic()
        WatchConnectivityBridge.shared.sendEntry(id: entry.id, date: entry.date, amountML: entry.amountML, source: entry.source)
        WidgetCenter.shared.reloadAllTimelines()
        Task {
            await NagScheduler.shared.handleWaterLogged(settings: settings, todayTotalML: store.todayTotalML())
        }
    }
}
