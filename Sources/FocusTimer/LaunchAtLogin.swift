import ServiceManagement
import Observation

@MainActor @Observable final class LaunchAtLogin {
    private var status: SMAppService.Status = SMAppService.mainApp.status
    private(set) var lastError: String?

    init() {}

    var isEnabled: Bool { status == .enabled || status == .requiresApproval }
    var requiresApproval: Bool { status == .requiresApproval }

    var statusText: String {
        switch status {
        case .enabled: return "Enabled"
        case .notRegistered: return "Disabled"
        case .requiresApproval: return "Requires approval in System Settings > General > Login Items"
        case .notFound: return "Not found (install to /Applications)"
        @unknown default: return "Unknown"
        }
    }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    func setEnabled(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
        refresh()
    }
}
