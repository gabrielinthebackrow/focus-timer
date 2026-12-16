// STUB: replaced in the shell phase.
import ServiceManagement
import Observation

@MainActor @Observable final class LaunchAtLogin {
    init() {}
    var isEnabled: Bool { false }
    var requiresApproval: Bool { false }
    var statusText: String { "" }
    var lastError: String? { nil }
    func refresh() {}
    func setEnabled(_ on: Bool) {}
}
