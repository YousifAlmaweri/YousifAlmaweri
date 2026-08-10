import SwiftUI
import WatchKit
import WaterKit

@main
struct HydrateNagWatchApp: App {
    @WKExtensionDelegateAdaptor(WatchExtensionDelegate.self) private var extensionDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var settings = SettingsStore.load()

    var body: some Scene {
        WindowGroup {
            WatchHomeView(settings: $settings)
                .environment(extensionDelegate.store)
                .task {
                    let granted = await NagScheduler.shared.requestAuthorization()
                    guard granted else { return }
                    await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: extensionDelegate.store.todayTotalML())
                    extensionDelegate.scheduleNextBackgroundRefresh()
                }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            extensionDelegate.store.refresh()
            Task {
                await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: extensionDelegate.store.todayTotalML())
            }
        }
        .onChange(of: settings) { _, newSettings in
            SettingsStore.save(newSettings)
            WatchConnectivityBridge.shared.sendSettings(newSettings)
            Task {
                await NagScheduler.shared.rescheduleAll(settings: newSettings, todayTotalML: extensionDelegate.store.todayTotalML())
            }
        }
    }
}
