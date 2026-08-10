import Foundation

/// All the knobs that control how aggressively HydrateNag nags.
/// Stored as JSON in the shared UserDefaults suite so both the iOS app and
/// the Watch app can read/write it (the Watch's copy is local to the Watch;
/// changes are pushed across via WatchConnectivityBridge).
public struct HydrationSettings: Codable, Equatable, Sendable {
    public var dailyGoalML: Int
    public var cupSizeML: Int
    public var activeStartHour: Int
    public var activeStartMinute: Int
    public var activeEndHour: Int
    public var activeEndMinute: Int
    /// Minutes between baseline "time to drink" reminders during active hours.
    public var reminderIntervalMinutes: Int
    /// If you haven't logged anything this many minutes after a reminder fires, nagging starts.
    public var nagAfterMinutes: Int
    /// Minutes between each escalating nag once nagging has started.
    public var nagRepeatMinutes: Int
    /// How many nags to fire per missed reminder before giving up until the next slot.
    public var maxNagsPerReminder: Int
    public var nagsEnabled: Bool

    public static let `default` = HydrationSettings(
        dailyGoalML: 2500,
        cupSizeML: 250,
        activeStartHour: 7,
        activeStartMinute: 0,
        activeEndHour: 22,
        activeEndMinute: 0,
        reminderIntervalMinutes: 60,
        nagAfterMinutes: 12,
        nagRepeatMinutes: 8,
        maxNagsPerReminder: 3,
        nagsEnabled: true
    )

    public init(
        dailyGoalML: Int,
        cupSizeML: Int,
        activeStartHour: Int,
        activeStartMinute: Int,
        activeEndHour: Int,
        activeEndMinute: Int,
        reminderIntervalMinutes: Int,
        nagAfterMinutes: Int,
        nagRepeatMinutes: Int,
        maxNagsPerReminder: Int,
        nagsEnabled: Bool
    ) {
        self.dailyGoalML = dailyGoalML
        self.cupSizeML = cupSizeML
        self.activeStartHour = activeStartHour
        self.activeStartMinute = activeStartMinute
        self.activeEndHour = activeEndHour
        self.activeEndMinute = activeEndMinute
        self.reminderIntervalMinutes = reminderIntervalMinutes
        self.nagAfterMinutes = nagAfterMinutes
        self.nagRepeatMinutes = nagRepeatMinutes
        self.maxNagsPerReminder = maxNagsPerReminder
        self.nagsEnabled = nagsEnabled
    }

    public func activeStart(on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: activeStartHour, minute: activeStartMinute, second: 0, of: day) ?? day
    }

    public func activeEnd(on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: activeEndHour, minute: activeEndMinute, second: 0, of: day) ?? day
    }
}

public enum SettingsStore {
    private static let key = "hydrationSettings.v1"

    public static func load() -> HydrationSettings {
        guard let data = SharedDefaults.suite.data(forKey: key),
              let decoded = try? JSONDecoder().decode(HydrationSettings.self, from: data)
        else { return .default }
        return decoded
    }

    public static func save(_ settings: HydrationSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        SharedDefaults.suite.set(data, forKey: key)
    }
}
