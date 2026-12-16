import SwiftUI
import FocusCore
import ServiceManagement

struct SettingsView: View {
    @Binding var preferences: Preferences
    private let launch = LaunchAtLogin()

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $preferences.soundEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Play sound")
                        Text("Repeats every few seconds until the alert is dismissed.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle(isOn: Binding(get: { launch.isEnabled }, set: { launch.setEnabled($0) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Launch at login")
                        Text(launch.statusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if let error = launch.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                if launch.requiresApproval {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Enable FocusTimer in System Settings > General > Login Items.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("Open Login Items Settings") {
                            SMAppService.openSystemSettingsLoginItems()
                        }
                        .modifier(GlassCapsuleButton())
                    }
                }
            } header: {
                Text("General")
            }

            Section {
                ForEach(0..<3, id: \.self) { index in
                    LabeledContent("Preset \(index + 1)") {
                        HStack(spacing: 6) {
                            TextField("Preset \(index + 1)", value: presetBinding(index), format: .number)
                                .labelsHidden()
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                                .frame(width: 60)
                            Text("min")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Timer presets")
            } footer: {
                Text("Shown as quick-start chips in the menu bar panel.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                minutesRow("Focus", value: $preferences.focusMinutes, range: 1...240)
                minutesRow("Short break", value: $preferences.shortBreakMinutes, range: 1...120)
                minutesRow("Long break", value: $preferences.longBreakMinutes, range: 1...240)
                LabeledContent("Long break after") {
                    HStack(spacing: 8) {
                        Text("\(preferences.sessionsBeforeLongBreak) sessions")
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .frame(minWidth: 60, alignment: .trailing)
                        Stepper("Long break after", value: $preferences.sessionsBeforeLongBreak, in: 1...12)
                            .labelsHidden()
                    }
                }
            } header: {
                Text("Pomodoro")
            } footer: {
                Text("Each phase ends with a full-screen alert. The next phase never starts automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380, height: 600)
        .onAppear { launch.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { notification in
            guard let window = notification.object as? NSWindow, window.title == "FocusTimer Settings" else { return }
            launch.refresh()
        }
    }

    private func presetBinding(_ index: Int) -> Binding<Int> {
        Binding(
            get: { preferences.presets[index] },
            set: { preferences.presets[index] = min(max($0, 1), 600) }
        )
    }

    private func minutesRow(_ title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                Text("\(value.wrappedValue) min")
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .frame(minWidth: 52, alignment: .trailing)
                Stepper(title, value: value, in: range)
                    .labelsHidden()
            }
        }
    }
}

private struct GlassCapsuleButton: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
        } else {
            content
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
    }
}

@MainActor final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?

    func show(preferences: Binding<Preferences>) {
        if let window, let hosting = window.contentViewController as? NSHostingController<SettingsView> {
            hosting.rootView = SettingsView(preferences: preferences)
        } else {
            let hosting = NSHostingController(rootView: SettingsView(preferences: preferences))
            let newWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 380, height: 520),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            newWindow.title = "FocusTimer Settings"
            newWindow.isReleasedWhenClosed = false
            newWindow.contentViewController = hosting
            newWindow.center()
            window = newWindow
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
