import Foundation
import SwiftData
import Observation

/// Owns the SwiftData container and is the single place that mutates
/// WaterEntry rows. iOS app, iOS widget (read-only), watch app, and watch
/// complication (read-only) each get their own instance pointed at either
/// the shared App Group container (iOS app + iOS widget, same device) or a
/// plain local container (watch app + watch complication, same device).
@MainActor
@Observable
public final class HydrationStore {

    public let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    public private(set) var entries: [WaterEntry] = []

    /// `useAppGroup` should be true on iOS (shared with the widget) and
    /// false on watchOS (App Groups on watchOS are scoped to the watch
    /// itself already, but a plain local store is simpler and avoids a
    /// container-URL mismatch between the watch app and its complication
    /// if one of them ever runs before the group entitlement provisions).
    public init(useAppGroup: Bool) {
        let schema = Schema([WaterEntry.self])
        let configuration: ModelConfiguration
        if useAppGroup,
           let groupURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: SharedDefaults.appGroupID)?
            .appendingPathComponent("HydrateNag.sqlite") {
            configuration = ModelConfiguration(schema: schema, url: groupURL)
        } else {
            configuration = ModelConfiguration(schema: schema)
        }

        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // Fall back to an in-memory store rather than crashing the app
            // if the on-disk store is somehow corrupt.
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            container = try! ModelContainer(for: schema, configurations: [fallback])
        }

        refresh()
    }

    public func refresh() {
        let descriptor = FetchDescriptor<WaterEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        entries = (try? context.fetch(descriptor)) ?? []
        syncQuickCache()
    }

    @discardableResult
    public func log(amountML: Int, source: String, date: Date = Date(), id: UUID = UUID()) -> WaterEntry {
        let entry = WaterEntry(id: id, date: date, amountML: amountML, source: source)
        context.insert(entry)
        try? context.save()
        refresh()
        SharedDefaults.recordDrink(at: date)
        return entry
    }

    /// Used when merging an entry that arrived from the paired device via
    /// WatchConnectivity, so we don't duplicate it if it's already here.
    public func insertIfMissing(id: UUID, date: Date, amountML: Int, source: String) {
        if entries.contains(where: { $0.id == id }) { return }
        let entry = WaterEntry(id: id, date: date, amountML: amountML, source: source)
        context.insert(entry)
        try? context.save()
        refresh()
        SharedDefaults.recordDrink(at: date)
    }

    public func delete(_ entry: WaterEntry) {
        context.delete(entry)
        try? context.save()
        refresh()
    }

    public func todayTotalML(calendar: Calendar = .current) -> Int {
        entries.total(on: Date(), calendar: calendar)
    }

    public func total(on day: Date, calendar: Calendar = .current) -> Int {
        entries.total(on: day, calendar: calendar)
    }

    /// Last 7 days including today, oldest first.
    public func lastSevenDaysTotals(calendar: Calendar = .current) -> [(day: Date, totalML: Int)] {
        (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return (day, total(on: day, calendar: calendar))
        }
    }

    private func syncQuickCache() {
        let settings = SettingsStore.load()
        SharedDefaults.recordQuickTotal(totalML: todayTotalML(), goalML: settings.dailyGoalML)
    }
}
