// STUB: replaced in the shell phase.
import AppKit

struct OverlayAction {
    let title: String
    let handler: () -> Void
}

struct OverlayContent {
    var title: String
    var detail: String
    var primary: OverlayAction
    var extend: OverlayAction?
    var cancel: OverlayAction?
}

@MainActor final class OverlayController {
    init() {}
    var isVisible: Bool { false }
    func show(_ content: OverlayContent, soundEnabled: Bool) {}
    func hide() {}
}
