import SwiftUI
import WaterKit

struct SettingsView: View {
    @Binding var settings: HydrationSettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Goal") {
                    Stepper("Daily goal: \(settings.dailyGoalML.mlDisplay)", value: $settings.dailyGoalML, in: 500...6000, step: 250)
                    Stepper("Cup size: \(settings.cupSizeML.mlDisplay)", value: $settings.cupSizeML, in: 100...1000, step: 50)
                }

                Section("Active hours") {
                    DatePicker("Start", selection: startBinding, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: endBinding, displayedComponents: .hourAndMinute)
                }

                Section {
                    Stepper("Remind every \(settings.reminderIntervalMinutes) min", value: $settings.reminderIntervalMinutes, in: 15...180, step: 15)
                } header: {
                    Text("Reminder cadence")
                }

                Section {
                    Toggle("Nag me until I drink", isOn: $settings.nagsEnabled)
                    if settings.nagsEnabled {
                        Stepper("Start nagging after \(settings.nagAfterMinutes) min", value: $settings.nagAfterMinutes, in: 5...60, step: 1)
                        Stepper("Nag every \(settings.nagRepeatMinutes) min", value: $settings.nagRepeatMinutes, in: 3...30, step: 1)
                        Stepper("Max \(settings.maxNagsPerReminder) nags per reminder", value: $settings.maxNagsPerReminder, in: 1...6, step: 1)
                    }
                } header: {
                    Text("Nagging")
                } footer: {
                    Text("If you don't log water within \(settings.nagAfterMinutes) minutes of a reminder, HydrateNag keeps nudging you every \(settings.nagRepeatMinutes) minutes, up to \(settings.maxNagsPerReminder) times, until you log a cup.")
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var startBinding: Binding<Date> {
        Binding(
            get: { dateFrom(hour: settings.activeStartHour, minute: settings.activeStartMinute) },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings.activeStartHour = comps.hour ?? 7
                settings.activeStartMinute = comps.minute ?? 0
            }
        )
    }

    private var endBinding: Binding<Date> {
        Binding(
            get: { dateFrom(hour: settings.activeEndHour, minute: settings.activeEndMinute) },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings.activeEndHour = comps.hour ?? 22
                settings.activeEndMinute = comps.minute ?? 0
            }
        )
    }

    private func dateFrom(hour: Int, minute: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
    }
}
