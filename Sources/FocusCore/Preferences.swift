import Foundation

public protocol KeyValueStore: AnyObject {
    func object(forKey defaultName: String) -> Any?
    func set(_ value: Any?, forKey defaultName: String)
}

extension UserDefaults: KeyValueStore {}

public struct Preferences: Equatable, Sendable {
    public var soundEnabled: Bool
    public var presets: [Int]
    public var focusMinutes: Int
    public var shortBreakMinutes: Int
    public var longBreakMinutes: Int
    public var sessionsBeforeLongBreak: Int

    public init() {
        soundEnabled = true
        presets = [25, 50, 90]
        focusMinutes = 25
        shortBreakMinutes = 5
        longBreakMinutes = 15
        sessionsBeforeLongBreak = 4
    }

    public static let `default` = Preferences()

    public func duration(of phase: PomodoroPhase) -> TimeInterval {
        switch phase {
        case .focus: return TimeInterval(min(max(focusMinutes, 1), 240)) * 60
        case .shortBreak: return TimeInterval(min(max(shortBreakMinutes, 1), 120)) * 60
        case .longBreak: return TimeInterval(min(max(longBreakMinutes, 1), 240)) * 60
        }
    }

    public static func load(from store: KeyValueStore) -> Preferences {
        var prefs = Preferences()
        if let sound = store.object(forKey: "soundEnabled") as? Bool {
            prefs.soundEnabled = sound
        }
        if let presets = store.object(forKey: "presets") as? [Int] {
            let defaults = Preferences().presets
            var normalized: [Int] = []
            for index in 0..<3 {
                let value = index < presets.count ? presets[index] : defaults[index]
                normalized.append(min(max(value, 1), 600))
            }
            prefs.presets = normalized
        }
        if let focus = store.object(forKey: "focusMinutes") as? Int {
            prefs.focusMinutes = min(max(focus, 1), 240)
        }
        if let shortBreak = store.object(forKey: "shortBreakMinutes") as? Int {
            prefs.shortBreakMinutes = min(max(shortBreak, 1), 120)
        }
        if let longBreak = store.object(forKey: "longBreakMinutes") as? Int {
            prefs.longBreakMinutes = min(max(longBreak, 1), 240)
        }
        if let sessions = store.object(forKey: "sessionsBeforeLongBreak") as? Int {
            prefs.sessionsBeforeLongBreak = min(max(sessions, 1), 12)
        }
        return prefs
    }

    public func save(to store: KeyValueStore) {
        store.set(soundEnabled, forKey: "soundEnabled")
        store.set(presets, forKey: "presets")
        store.set(focusMinutes, forKey: "focusMinutes")
        store.set(shortBreakMinutes, forKey: "shortBreakMinutes")
        store.set(longBreakMinutes, forKey: "longBreakMinutes")
        store.set(sessionsBeforeLongBreak, forKey: "sessionsBeforeLongBreak")
    }
}
