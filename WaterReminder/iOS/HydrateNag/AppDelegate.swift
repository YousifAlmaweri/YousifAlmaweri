import UIKit
import UserNotifications
import BackgroundTasks
import WidgetKit
import WaterKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    static let backgroundTaskIdentifier = "com.yousifalmaweri.hydratenag.refresh"

    let store = HydrationStore(useAppGroup: true)

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NagScheduler.shared.registerCategories()

        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.backgroundTaskIdentifier, using: nil) { task in
            self.handleBackgroundRefresh(task: task as! BGAppRefreshTask)
        }

        WatchConnectivityBridge.shared.onEntryReceived = { [weak self] id, date, amountML, source in
            guard let self else { return }
            self.store.insertIfMissing(id: id, date: date, amountML: amountML, source: source)
            WidgetCenter.shared.reloadAllTimelines()
            let settings = SettingsStore.load()
            Task {
                await NagScheduler.shared.handleWaterLogged(settings: settings, todayTotalML: self.store.todayTotalML())
            }
        }
        WatchConnectivityBridge.shared.onSettingsReceived = { settings in
            SettingsStore.save(settings)
            Task {
                await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: self.store.todayTotalML())
            }
        }
        WatchConnectivityBridge.shared.activate()

        scheduleBackgroundRefresh()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        scheduleBackgroundRefresh()
    }

    private func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 45 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) {
        scheduleBackgroundRefresh()
        let settings = SettingsStore.load()
        let refreshTask = Task {
            await NagScheduler.shared.rescheduleAll(settings: settings, todayTotalML: store.todayTotalML())
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            refreshTask.cancel()
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge, .list]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let settings = SettingsStore.load()

        switch response.actionIdentifier {
        case NagScheduler.logCupAction:
            let entry = store.log(amountML: settings.cupSizeML, source: "iOS-notification")
            NagScheduler.shared.playDrinkHaptic()
            WatchConnectivityBridge.shared.sendEntry(id: entry.id, date: entry.date, amountML: entry.amountML, source: entry.source)
            WidgetCenter.shared.reloadAllTimelines()
            await NagScheduler.shared.handleWaterLogged(settings: settings, todayTotalML: store.todayTotalML())

        case NagScheduler.snoozeAction:
            NagScheduler.shared.snoozeCurrentNag()

        default:
            break
        }
    }
}
