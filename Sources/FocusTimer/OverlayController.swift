import AppKit
import SwiftUI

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

private final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor final class OverlayController {
    private var windows: [OverlayWindow] = []
    private var content: OverlayContent?
    private var soundTimer: Timer?
    private var soundPlayer: NSSound?
    private var keyMonitor: Any?
    private var screenObserver: NSObjectProtocol?

    init() {}

    var isVisible: Bool { !windows.isEmpty }

    func show(_ content: OverlayContent, soundEnabled: Bool) {
        hide()
        self.content = content
        buildWindows(for: content)
        installKeyMonitor()
        observeScreens()
        if soundEnabled {
            startSound()
        }
    }

    func hide() {
        soundTimer?.invalidate()
        soundTimer = nil
        soundPlayer?.stop()
        soundPlayer = nil

        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }

        closeWindows()
        content = nil
    }

    private func perform(_ action: OverlayAction) {
        hide()
        action.handler()
    }

    private func buildWindows(for content: OverlayContent) {
        let screens = NSScreen.screens
        for screen in screens {
            let window = OverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.setFrame(screen.frame, display: true)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.isReleasedWhenClosed = false

            let hosting = NSHostingView(rootView: OverlayView(content: content, perform: { [weak self] action in
                MainActor.assumeIsolated {
                    self?.perform(action)
                }
            }))
            hosting.frame = NSRect(origin: .zero, size: screen.frame.size)
            window.contentView = hosting
            window.alphaValue = 0
            windows.append(window)
        }

        guard !windows.isEmpty else { return }

        NSApp.activate(ignoringOtherApps: true)
        let mainFrame = NSScreen.main?.frame
        let keyWindow = windows.first { window in
            if let mainFrame {
                return window.frame == mainFrame
            }
            return false
        } ?? windows[0]
        keyWindow.makeKeyAndOrderFront(nil)
        for window in windows where window !== keyWindow {
            window.orderFrontRegardless()
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            for window in windows {
                window.animator().alphaValue = 1
            }
        }
    }

    private func closeWindows() {
        for window in windows {
            window.orderOut(nil)
            window.close()
        }
        windows.removeAll()
    }

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            let keyCode = event.keyCode
            let handled = MainActor.assumeIsolated { () -> Bool in
                guard let eventWindow = event.window,
                      self.windows.contains(where: { $0 === eventWindow }) else { return false }
                switch keyCode {
                case 36, 76:
                    guard let content = self.content else { return false }
                    self.perform(content.primary)
                    return true
                case 53:
                    guard let content = self.content else { return false }
                    self.perform(content.cancel ?? content.primary)
                    return true
                default:
                    return false
                }
            }
            return handled ? nil : event
        }
    }

    private func observeScreens() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.rebuildWindows()
            }
        }
    }

    private func rebuildWindows() {
        guard let content else { return }
        closeWindows()
        buildWindows(for: content)
    }

    private func startSound() {
        playSound()
        let timer = Timer(timeInterval: 4, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.playSound()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        soundTimer = timer
    }

    private func playSound() {
        soundPlayer?.stop()
        let sound = NSSound(named: "Glass")
        sound?.play()
        soundPlayer = sound
    }
}
