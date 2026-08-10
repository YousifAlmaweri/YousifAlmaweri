import WatchKit
import UserNotifications
import WaterKit

final class WatchExtensionDelegate: NSObject, WKExtensionDelegate {
    let store = HydrationStore(useAppGroup: true)

    func applicationDidFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        NagScheduler.shared.registerCategories()

        WatchConnectivityBridge.shared.onEntryReceived = { [weak self] id, date, amountML, source in
            guard let self else { return }
            self.store.insertIfMissing(id: id, date: date, amountML: amountML, source: source)
            let settings = SettingsStore.load()
            Task {
                await NagScheduler.shared.handleWaterLogged(settings: settings, todayTotalML: self.store.todayTotalML())
            }
        }
        WatchConnectivityBridge.shared.onSettingsReceived = { [weak self] settings in
            guard let self else { return }
            SettingsStore.save(settings)
            Task {
                await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: self.store.todayTotalML())
            }
        }
        WatchConnectivityBridge.shared.activate()
    }

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        for task in backgroundTasks {
            switch task {
            case let refreshTask as WKApplicationRefreshBackgroundTask:
                let settings = SettingsStore.load()
                Task {
                    await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: store.todayTotalML())
                    scheduleNextBackgroundRefresh()
                    refreshTask.setTaskCompletedWithSnapshot(false)
                }
            default:
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }

    func scheduleNextBackgroundRefresh() {
        WKExtension.shared().scheduleBackgroundRefresh(
            withPreferredDate: Date(timeIntervalSinceNow: 45 * 60),
            userInfo: nil
        ) { _ in }
    }
}

extension WatchExtensionDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let settings = SettingsStore.load()

        switch response.actionIdentifier {
        case NagScheduler.logCupAction:
            let entry = store.log(amountML: settings.cupSizeML, source: "watchOS-notification")
            NagScheduler.shared.playDrinkHaptic()
            WatchConnectivityBridge.shared.sendEntry(id: entry.id, date: entry.date, amountML: entry.amountML, source: entry.source)
            await NagScheduler.shared.handleWaterLogged(settings: settings, todayTotalML: store.todayTotalML())

        case NagScheduler.snoozeAction:
            NagScheduler.shared.snoozeCurrentNag()

        default:
            break
        }
    }
}
