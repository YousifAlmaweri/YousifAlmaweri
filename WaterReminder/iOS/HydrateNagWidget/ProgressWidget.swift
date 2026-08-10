import WidgetKit
import SwiftUI
import WaterKit

struct HydrationEntry: TimelineEntry {
    let date: Date
    let totalML: Int
    let goalML: Int
}

struct HydrationProvider: TimelineProvider {
    func placeholder(in context: Context) -> HydrationEntry {
        HydrationEntry(date: Date(), totalML: 750, goalML: 2500)
    }

    func getSnapshot(in context: Context, completion: @escaping (HydrationEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HydrationEntry>) -> Void) {
        let entry = currentEntry()
        // Widgets can't observe the store directly, so refresh periodically;
        // the app also proactively calls WidgetCenter.reloadAllTimelines()
        // whenever a drink is logged for a near-instant update.
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func currentEntry() -> HydrationEntry {
        let total = SharedDefaults.todayQuickTotalML() ?? 0
        let goal = SharedDefaults.quickGoalML
        return HydrationEntry(date: Date(), totalML: total, goalML: goal)
    }
}

struct ProgressWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HydrationEntry

    private var progress: Double {
        entry.goalML > 0 ? Double(entry.totalML) / Double(entry.goalML) : 0
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                ProgressRing(progress: progress, lineWidth: 6)
                Text(entry.totalML >= 1000 ? String(format: "%.1fL", Double(entry.totalML) / 1000) : "\(entry.totalML)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
            }
            .padding(4)

        case .accessoryRectangular:
            HStack(spacing: 10) {
                ProgressRing(progress: progress, lineWidth: 5)
                    .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("HydrateNag").font(.caption2).foregroundStyle(.secondary)
                    Text("\(entry.totalML.mlDisplay) / \(entry.goalML.mlDisplay)")
                        .font(.caption.weight(.semibold))
                }
            }

        default:
            VStack(spacing: 10) {
                ProgressRing(progress: progress, lineWidth: 10)
                    .frame(width: 80, height: 80)
                Text("\(entry.totalML.mlDisplay) / \(entry.goalML.mlDisplay)")
                    .font(.caption.weight(.semibold))
            }
            .padding()
        }
    }
}

struct ProgressWidget: Widget {
    let kind = "ProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HydrationProvider()) { entry in
            ProgressWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Water Progress")
        .description("See today's water intake at a glance.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}
