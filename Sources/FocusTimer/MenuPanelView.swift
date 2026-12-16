import AppKit
import FocusCore
import Observation
import SwiftUI

@Observable
private final class CustomMinutes {
    var text = "25"

    var minutes: Int? {
        guard let value = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              AppModel.customMinutesRange.contains(value) else { return nil }
        return value
    }
}

struct MenuPanelView: View {
    let model: AppModel
    let closePanel: () -> Void

    private let customMinutes = CustomMinutes()

    var body: some View {
        @Bindable var customMinutes = customMinutes

        VStack(alignment: .leading, spacing: 12) {
            Picker("Mode", selection: Binding(
                get: { model.mode },
                set: { model.setMode($0) }
            )) {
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
                        HStack {
                            Text(model.cycle.phase == .shortBreak ? "Short break" : "Long break")
                            counterText
                        }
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
            } else if model.engine.state == .idle && model.mode == .single {
                HStack {
                    ForEach(Array(model.preferences.presets.enumerated()), id: \.offset) { _, minutes in
                        Button("\(minutes) min") {
                            model.startSingle(minutes: minutes)
                        }
                    }
                }
                HStack {
                    TextField("Minutes", text: $customMinutes.text)
                        .frame(width: 70)
                    Button("Start") {
                        if let minutes = customMinutes.minutes {
                            model.startSingle(minutes: minutes)
                        }
                    }
                    .disabled(customMinutes.minutes == nil)
                }
            } else if model.engine.state == .idle {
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
        Text("Focus \(model.cycle.focusIndex) of \(model.cycle.sessionsBeforeLongBreak)")
    }
}
