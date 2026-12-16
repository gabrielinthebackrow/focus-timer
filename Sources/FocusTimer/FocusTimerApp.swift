import AppKit
import Observation
import SwiftUI

@main
enum FocusTimerMain {
    @MainActor private static var appDelegate: AppDelegate?

    static func main() {
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            let delegate = AppDelegate()
            appDelegate = delegate
            app.delegate = delegate
            app.run()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel?
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = AppModel()
        self.model = model

        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
            button.target = self
            button.action = #selector(togglePopover(_:))
        }
        self.statusItem = statusItem

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: MenuPanelView(model: model) { [weak self] in
            self?.popover?.close()
        })
        self.popover = popover

        observeModel()
    }

    private func observeModel() {
        withObservationTracking {
            updateStatusItem()
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.observeModel()
                }
            }
        }
    }

    private func updateStatusItem() {
        guard let button = statusItem?.button, let model else { return }
        if let title = model.menuBarTitle {
            button.image = nil
            button.title = title
        } else {
            let image = NSImage(systemSymbolName: "timer", accessibilityDescription: "FocusTimer")
            image?.isTemplate = true
            button.image = image
            button.title = ""
        }
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let popover, let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}
