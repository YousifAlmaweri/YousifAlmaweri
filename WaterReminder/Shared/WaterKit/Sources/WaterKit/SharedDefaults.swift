import Foundation

/// Central place for anything that has to be agreed on by every target
/// (iOS app, iOS widget, watch app, watch complication).
public enum SharedDefaults {

    /// Must match the App Group configured on every target's entitlements.
    /// Note: an App Group only shares a container *on one device* — it does
    /// NOT sync data between an iPhone and a paired Watch. That's what
    /// WatchConnectivityBridge is for.
    public static let appGroupID = "group.com.yousifalmaweri.hydratenag"

    public static var suite: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    // MARK: - Lightweight cached values for widgets/complications.
    // Widgets can't spin up SwiftData cheaply on every timeline refresh,
    // so we mirror the numbers they need into plain UserDefaults whenever
    // the store changes.

    private enum Key {
        static let todayTotalML = "todayTotalML"
        static let todayDateStamp = "todayDateStamp"
        static let dailyGoalML = "dailyGoalML"
        static let lastDrinkAt = "lastDrinkAt"
    }

    public static func recordQuickTotal(totalML: Int, goalML: Int, date: Date = Date()) {
        let d = suite
        d.set(totalML, forKey: Key.todayTotalML)
        d.set(goalML, forKey: Key.dailyGoalML)
        d.set(Self.dayStamp(for: date), forKey: Key.todayDateStamp)
    }

    public static func recordDrink(at date: Date = Date()) {
        suite.set(date.timeIntervalSince1970, forKey: Key.lastDrinkAt)
    }

    public static var lastDrinkAt: Date? {
        let t = suite.double(forKey: Key.lastDrinkAt)
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    /// Returns nil if the cached total isn't from today (avoids showing
    /// yesterday's number while the app hasn't launched yet).
    public static func todayQuickTotalML(reference date: Date = Date()) -> Int? {
        guard suite.string(forKey: Key.todayDateStamp) == dayStamp(for: date) else { return nil }
        return suite.integer(forKey: Key.todayTotalML)
    }

    public static var quickGoalML: Int {
        let g = suite.integer(forKey: Key.dailyGoalML)
        return g > 0 ? g : HydrationSettings.default.dailyGoalML
    }

    private static func dayStamp(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = .current
        return f.string(from: date)
    }
}
