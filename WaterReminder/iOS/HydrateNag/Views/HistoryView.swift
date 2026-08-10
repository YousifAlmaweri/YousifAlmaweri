import SwiftUI
import Charts
import WaterKit

struct HistoryView: View {
    @Environment(HydrationStore.self) private var store

    private var lastWeek: [(day: Date, totalML: Int)] { store.lastSevenDaysTotals() }

    var body: some View {
        NavigationStack {
            List {
                Section("Last 7 days") {
                    Chart(lastWeek, id: \.day) { point in
                        BarMark(
                            x: .value("Day", point.day, unit: .day),
                            y: .value("Water", point.totalML)
                        )
                        .foregroundStyle(.cyan)
                        .cornerRadius(4)
                    }
                    .frame(height: 200)
                    .padding(.vertical, 8)
                }

                Section("Today's log") {
                    if store.entries.filter({ Calendar.current.isDateInToday($0.date) }).isEmpty {
                        Text("Nothing logged yet today.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.entries.filter { Calendar.current.isDateInToday($0.date) }) { entry in
                            HStack {
                                Image(systemName: "drop.fill").foregroundStyle(.cyan)
                                Text(entry.amountML.mlDisplay)
                                Spacer()
                                Text(entry.date.formatted(date: .omitted, time: .shortened))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onDelete { offsets in
                            let todays = store.entries.filter { Calendar.current.isDateInToday($0.date) }
                            offsets.map { todays[$0] }.forEach(store.delete)
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }
}
