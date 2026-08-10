import SwiftUI
import WaterKit

struct WatchSettingsView: View {
    @Binding var settings: HydrationSettings

    var body: some View {
        Form {
            Stepper("Goal: \(settings.dailyGoalML.mlDisplay)", value: $settings.dailyGoalML, in: 500...6000, step: 250)
            Stepper("Cup: \(settings.cupSizeML.mlDisplay)", value: $settings.cupSizeML, in: 100...1000, step: 50)
            Stepper("Every \(settings.reminderIntervalMinutes)m", value: $settings.reminderIntervalMinutes, in: 15...180, step: 15)
            Toggle("Nag me", isOn: $settings.nagsEnabled)
        }
        .navigationTitle("Settings")
    }
}
