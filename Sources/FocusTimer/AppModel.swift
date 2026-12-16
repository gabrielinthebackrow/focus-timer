import AppKit
import FocusCore
import Observation

@MainActor
@Observable
final class AppModel {
    enum Mode: String {
        case single, pomodoro
    }

    var mode: Mode {
        didSet {
            guard mode != oldValue else { return }
            guard engine.state == .idle else {
                mode = oldValue
                return
            }
            UserDefaults.standard.set(mode.rawValue, forKey: "mode")
        }
    }

    var preferences: Preferences {
        didSet {
            guard preferences != oldValue else { return }
            preferences.save(to: UserDefaults.standard)
            if engine.state == .idle {
                cycle.sessionsBeforeLongBreak = preferences.sessionsBeforeLongBreak
            }
        }
    }

    private(set) var engine = TimerEngine()
    private(set) var cycle: PomodoroCycle
    private(set) var activeIsPomodoro = false
    private(set) var now = Date()

    let overlay = OverlayController()

    private var timer: Timer?
    private var wakeObserver: NSObjectProtocol?

    init() {
        let storedMode = UserDefaults.standard.string(forKey: "mode")
        mode = storedMode.flatMap { Mode(rawValue: $0) } ?? .single
        let loadedPreferences = Preferences.load(from: UserDefaults.standard)
        preferences = loadedPreferences
        cycle = PomodoroCycle(sessionsBeforeLongBreak: loadedPreferences.sessionsBeforeLongBreak)

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
            }
        }
    }

    var menuBarTitle: String? {
        guard engine.state != .idle, engine.state != .finished else { return nil }
        return TimeFormat.menuBarLabel(
            remaining: engine.remaining(at: now),
            phase: activeIsPomodoro ? cycle.phase : nil,
            paused: engine.isPaused
        )
    }

    nonisolated static let customMinutesRange = 1...600

    func startSingle(minutes: Int) {
        guard engine.state == .idle, Self.customMinutesRange.contains(minutes) else { return }
        activeIsPomodoro = false
        engine.start(duration: TimeInterval(minutes) * 60)
        now = Date()
    }

    func startFocus() {
        guard engine.state == .idle else { return }
        cycle.sessionsBeforeLongBreak = preferences.sessionsBeforeLongBreak
        activeIsPomodoro = true
        engine.start(duration: preferences.duration(of: cycle.phase))
        now = Date()
    }

    func togglePause() {
        if engine.isRunning {
            engine.pause()
            if engine.state == .finished {
                now = Date()
                finish()
                return
            }
        } else if engine.isPaused {
            engine.resume()
        }
        now = Date()
    }

    func stop() {
        engine.stop()
        cycle.reset()
        cycle.sessionsBeforeLongBreak = preferences.sessionsBeforeLongBreak
        overlay.hide()
        activeIsPomodoro = false
        now = Date()
    }

    func addFiveMinutes() {
        engine.addTime(300)
        now = Date()
    }

    private func tick() {
        let current = Date()
        now = current
        if engine.tick(current) {
            finish()
        }
    }

    private func finish() {
        let detail = "\(TimeFormat.sessionLength(engine.sessionLength)) session"
        let content: OverlayContent

        if activeIsPomodoro {
            let next = cycle.nextPhase
            content = OverlayContent(
                title: cycle.phase == .focus ? "Focus done" : "Break over",
                detail: detail,
                primary: OverlayAction(title: next == .focus ? "Start focus" : "Start break") { [weak self] in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        let previousPhase = self.cycle.phase
                        self.cycle.advance()
                        if previousPhase == .longBreak {
                            self.cycle.sessionsBeforeLongBreak = self.preferences.sessionsBeforeLongBreak
                        }
                        self.engine.start(duration: self.preferences.duration(of: self.cycle.phase))
                        self.now = Date()
                    }
                },
                extend: OverlayAction(title: "+5 min") { [weak self] in
                    MainActor.assumeIsolated {
                        self?.addFiveMinutes()
                    }
                },
                cancel: OverlayAction(title: "Stop") { [weak self] in
                    MainActor.assumeIsolated {
                        self?.stop()
                    }
                }
            )
        } else {
            content = OverlayContent(
                title: "Time's up",
                detail: detail,
                primary: OverlayAction(title: "Dismiss") { [weak self] in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.engine.stop()
                        self.now = Date()
                    }
                },
                extend: OverlayAction(title: "+5 min") { [weak self] in
                    MainActor.assumeIsolated {
                        self?.addFiveMinutes()
                    }
                },
                cancel: nil
            )
        }

        overlay.show(content, soundEnabled: preferences.soundEnabled)
    }
}
