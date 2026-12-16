// STUB: replaced in the shell phase.
import SwiftUI
import FocusCore

struct SettingsView: View {
    @Binding var preferences: Preferences

    var body: some View {
        Text("")
    }
}

@MainActor final class SettingsWindowController {
    static let shared = SettingsWindowController()
    func show(preferences: Binding<Preferences>) {}
}
