import SwiftUI
import FocusCore
import ServiceManagement

struct SettingsView: View {
    @Binding var preferences: Preferences
    private let launch = LaunchAtLogin()

    var body: some View {
        Form {
            Section("General") {
                Toggle("Play sound when the alert appears", isOn: $preferences.soundEnabled)
                Toggle("Launch at login", isOn: Binding(get: { launch.isEnabled }, set: { launch.setEnabled($0) }))
                VStack(alignment: .leading, spacing: 4) {
                    Text(launch.statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let error = launch.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    if launch.requiresApproval {
                        Text("Enable FocusTimer in System Settings > General > Login Items.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("Open Login Items Settings") {
                            SMAppService.openSystemSettingsLoginItems()
                        }
                    }
                }
            }

            Section("Single timer presets (minutes)") {
                ForEach(0..<3, id: \.self) { index in
                    TextField("Preset \(index + 1)", value: presetBinding(index), format: .number)
                }
            }

            Section("Pomodoro (minutes)") {
                Stepper("Focus: \(preferences.focusMinutes)", value: $preferences.focusMinutes, in: 1...240)
                Stepper("Short break: \(preferences.shortBreakMinutes)", value: $preferences.shortBreakMinutes, in: 1...120)
                Stepper("Long break: \(preferences.longBreakMinutes)", value: $preferences.longBreakMinutes, in: 1...240)
                Stepper("Sessions before long break: \(preferences.sessionsBeforeLongBreak)", value: $preferences.sessionsBeforeLongBreak, in: 1...12)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380, height: 560)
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
