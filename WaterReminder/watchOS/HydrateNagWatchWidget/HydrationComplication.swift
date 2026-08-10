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
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func currentEntry() -> HydrationEntry {
        HydrationEntry(date: Date(), totalML: SharedDefaults.todayQuickTotalML() ?? 0, goalML: SharedDefaults.quickGoalML)
    }
}

struct HydrationComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HydrationEntry

    private var progress: Double {
        entry.goalML > 0 ? Double(entry.totalML) / Double(entry.goalML) : 0
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                ProgressRing(progress: progress, lineWidth: 5)
                Text("\(Int(progress * 100))%")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }

        case .accessoryRectangular:
            HStack(spacing: 8) {
                ProgressRing(progress: progress, lineWidth: 4)
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading) {
                    Text("HydrateNag").font(.caption2).foregroundStyle(.secondary)
                    Text("\(entry.totalML.mlDisplay) / \(entry.goalML.mlDisplay)")
                        .font(.caption.weight(.semibold))
                }
            }

        case .accessoryInline:
            Text("💧 \(entry.totalML.mlDisplay)/\(entry.goalML.mlDisplay)")

        default:
            Text(entry.totalML.mlDisplay)
        }
    }
}

struct HydrationComplication: Widget {
    let kind = "HydrationComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HydrationProvider()) { entry in
            HydrationComplicationView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Water Progress")
        .description("Today's hydration progress on your watch face.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct HydrateNagWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        HydrationComplication()
    }
}
