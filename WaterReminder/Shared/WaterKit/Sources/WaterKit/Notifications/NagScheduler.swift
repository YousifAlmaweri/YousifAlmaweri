import Foundation
import UserNotifications
#if os(watchOS)
import WatchKit
#endif

/// The "bugs me to drink" engine. Shared verbatim between the iOS app and
/// the Watch app — each device schedules and cancels its own local
/// notifications independently, so both nag you even if the other device
/// is out of range.
///
/// iOS limits an app to 64 pending local notifications at a time, so we
/// don't try to schedule the whole day up front. Instead we keep a rolling
/// window of the next few reminder "slots" scheduled, each with its own
/// escalating nag chain, and we recompute that window every time the app
/// is opened, water is logged, settings change, or a background refresh
/// task runs.
@MainActor
public final class NagScheduler {
    public static let shared = NagScheduler()
    private init() {}

    public static let categoryIdentifier = "WATER_REMINDER"
    public static let logCupAction = "LOG_CUP"
    public static let snoozeAction = "SNOOZE_15"

    /// How many upcoming base reminders to keep scheduled at once.
    /// 6 slots * (1 base + up to 3 nags) = at most 24 pending requests,
    /// comfortably under the 64-notification system limit.
    private let rollingWindowSlots = 6

    private var center: UNUserNotificationCenter { .current() }

    // MARK: - Setup

    public func requestAuthorization() async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        registerCategories()
        return granted
    }

    public func registerCategories() {
        let logAction = UNNotificationAction(
            identifier: Self.logCupAction,
            title: "Log a cup",
            options: []
        )
        let snoozeAction = UNNotificationAction(
            identifier: Self.snoozeAction,
            title: "Snooze 15 min",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [logAction, snoozeAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        center.setNotificationCategories([category])
    }

    // MARK: - Core scheduling

    /// Call after: app becomes active, water logged, settings changed,
    /// a nag was snoozed, or a background refresh task fires.
    public func rescheduleAll(settings: HydrationSettings, todayTotalML: Int, now: Date = Date()) async {
        let pending = await center.pendingNotificationRequests()
        let ourIdentifiers = pending.map(\.identifier).filter { $0.hasPrefix("reminder-") || $0.hasPrefix("nag-") }
        center.removePendingNotificationRequests(withIdentifiers: ourIdentifiers)

        guard settings.nagsEnabled, todayTotalML < settings.dailyGoalML else { return }

        let slots = upcomingSlots(settings: settings, now: now, limit: rollingWindowSlots)
        for slot in slots {
            scheduleReminder(at: slot, settings: settings)
        }
    }

    /// Water was just logged (from either device, or from a notification
    /// action). Silence any nags that are currently pending — you already
    /// did the thing they were nagging about — then rebuild the window.
    public func handleWaterLogged(settings: HydrationSettings, todayTotalML: Int, now: Date = Date()) async {
        let pending = await center.pendingNotificationRequests()
        let nagIdentifiers = pending.map(\.identifier).filter { $0.hasPrefix("nag-") }
        center.removePendingNotificationRequests(withIdentifiers: nagIdentifiers)
        await rescheduleAll(settings: settings, todayTotalML: todayTotalML, now: now)
    }

    /// User tapped "Snooze 15 min" on a notification: cancel the rest of
    /// that reminder's nag chain and pop in a single one-off nag later.
    public func snoozeCurrentNag(minutes: Int = 15, now: Date = Date()) {
        let fireDate = now.addingTimeInterval(TimeInterval(minutes * 60))
        let content = makeContent(
            title: "Still thirsty?",
            body: "You snoozed this reminder — here's your nudge back.",
            isNag: true
        )
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate),
            repeats: false
        )
        let request = UNNotificationRequest(identifier: "nag-snooze-\(UUID().uuidString)", content: content, trigger: trigger)
        center.add(request)
    }

    public func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    // MARK: - Slot math

    private func upcomingSlots(settings: HydrationSettings, now: Date, limit: Int) -> [Date] {
        let calendar = Calendar.current
        var slots: [Date] = []
        var day = now
        var guardDays = 0

        while slots.count < limit && guardDays < 3 {
            let start = settings.activeStart(on: day, calendar: calendar)
            let end = settings.activeEnd(on: day, calendar: calendar)
            var cursor = start
            while cursor <= end && slots.count < limit {
                if cursor > now {
                    slots.append(cursor)
                }
                cursor = cursor.addingTimeInterval(TimeInterval(settings.reminderIntervalMinutes * 60))
            }
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day)) else { break }
            day = nextDay
            guardDays += 1
        }
        return slots
    }

    private func scheduleReminder(at slot: Date, settings: HydrationSettings) {
        let slotKey = Int(slot.timeIntervalSince1970)

        let baseContent = makeContent(
            title: "Time to drink water 💧",
            body: "Log a \(settings.cupSizeML)ml cup to stay on track today.",
            isNag: false
        )
        addCalendarRequest(identifier: "reminder-\(slotKey)", content: baseContent, fireDate: slot)

        guard settings.nagsEnabled, settings.maxNagsPerReminder > 0 else { return }

        for nagIndex in 1...settings.maxNagsPerReminder {
            let delayMinutes = settings.nagAfterMinutes + (nagIndex - 1) * settings.nagRepeatMinutes
            let nagDate = slot.addingTimeInterval(TimeInterval(delayMinutes * 60))
            let urgency = nagIndex == settings.maxNagsPerReminder ? "Last call" : "Still haven't had water"
            let nagContent = makeContent(
                title: "\(urgency) 🚰",
                body: "It's been a while — a quick \(settings.cupSizeML)ml cup takes 10 seconds.",
                isNag: true
            )
            addCalendarRequest(identifier: "nag-\(slotKey)-\(nagIndex)", content: nagContent, fireDate: nagDate)
        }
    }

    private func addCalendarRequest(identifier: String, content: UNMutableNotificationContent, fireDate: Date) {
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    private func makeContent(title: String, body: String, isNag: Bool) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = Self.categoryIdentifier
        // .timeSensitive breaks through Focus modes without needing the
        // (Apple-approval-gated) Critical Alerts entitlement.
        content.interruptionLevel = isNag ? .timeSensitive : .active
        return content
    }

    // MARK: - Haptics (Watch only)

    public func playDrinkHaptic() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
    }

    public func playNagHaptic() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #endif
    }
}
