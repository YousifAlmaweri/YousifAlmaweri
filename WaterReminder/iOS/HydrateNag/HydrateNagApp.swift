import SwiftUI
import WaterKit

@main
struct HydrateNagApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var settings = SettingsStore.load()

    var body: some Scene {
        WindowGroup {
            RootView(settings: $settings)
                .environment(appDelegate.store)
                .task {
                    let granted = await NagScheduler.shared.requestAuthorization()
                    guard granted else { return }
                    await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: appDelegate.store.todayTotalML())
                }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            appDelegate.store.refresh()
            Task {
                await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: appDelegate.store.todayTotalML())
            }
        }
        .onChange(of: settings) { _, newSettings in
            SettingsStore.save(newSettings)
            WatchConnectivityBridge.shared.sendSettings(newSettings)
            Task {
                await NagScheduler.shared.rescheduleAll(settings: newSettings, todayTotalML: appDelegate.store.todayTotalML())
            }
        }
    }
}
