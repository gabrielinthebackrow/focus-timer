import AppKit
import FocusCore
import Observation
import SwiftUI

@Observable
private final class CustomMinutes {
    var value = 25
}

struct MenuPanelView: View {
    let model: AppModel
    let closePanel: () -> Void

    private let customMinutes = CustomMinutes()

    var body: some View {
        @Bindable var model = model
        @Bindable var customMinutes = customMinutes

        VStack(alignment: .leading, spacing: 12) {
            Picker("Mode", selection: $model.mode) {
                Text("Single timer").tag(AppModel.Mode.single)
                Text("Pomodoro").tag(AppModel.Mode.pomodoro)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .disabled(model.engine.state != .idle)

            if model.engine.isActive {
                Text(TimeFormat.clock(model.engine.remaining(at: model.now)))
                    .font(.system(size: 42, weight: .medium, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .center)

                if model.activeIsPomodoro {
                    if model.cycle.phase == .focus {
                        counterText
                    } else {
                        Text(model.cycle.phase == .shortBreak ? "Short break" : "Long break")
                    }
                }

                HStack {
                    Button(model.engine.isPaused ? "Resume" : "Pause") {
                        model.togglePause()
                    }
                    Button("Stop") {
                        model.stop()
                    }
                    Button("+5 min") {
                        model.addFiveMinutes()
                    }
                }
            } else if model.mode == .single {
                HStack {
                    ForEach(Array(model.preferences.presets.enumerated()), id: \.offset) { _, minutes in
                        Button("\(minutes) min") {
                            model.startSingle(minutes: minutes)
                        }
                    }
                }
                HStack {
                    TextField("Minutes", value: $customMinutes.value, format: .number)
                        .frame(width: 70)
                    Button("Start") {
                        model.startSingle(minutes: customMinutes.value)
                    }
                    .disabled(customMinutes.value < 1)
                }
            } else {
                Button("Start focus") {
                    model.startFocus()
                }
                counterText
            }

            Divider()

            HStack {
                Spacer()
                Button("Settings...") {
                    closePanel()
                    NSApp.activate(ignoringOtherApps: true)
                    SettingsWindowController.shared.show(preferences: Binding(
                        get: { model.preferences },
                        set: { model.preferences = $0 }
                    ))
                }
                Button("Quit") {
                    NSApp.terminate(nil)
                }
            }
        }
        .frame(width: 280)
        .padding(12)
    }

    private var counterText: some View {
        Text("Focus \(model.cycle.focusIndex) of \(model.preferences.sessionsBeforeLongBreak)")
    }
}
