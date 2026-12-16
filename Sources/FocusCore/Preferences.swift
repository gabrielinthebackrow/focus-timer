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
        case .focus: return TimeInterval(focusMinutes * 60)
        case .shortBreak: return TimeInterval(shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(longBreakMinutes * 60)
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
                normalized.append(index < presets.count ? presets[index] : defaults[index])
            }
            prefs.presets = normalized
        }
        if let focus = store.object(forKey: "focusMinutes") as? Int {
            prefs.focusMinutes = max(1, focus)
        }
        if let shortBreak = store.object(forKey: "shortBreakMinutes") as? Int {
            prefs.shortBreakMinutes = max(1, shortBreak)
        }
        if let longBreak = store.object(forKey: "longBreakMinutes") as? Int {
            prefs.longBreakMinutes = max(1, longBreak)
        }
        if let sessions = store.object(forKey: "sessionsBeforeLongBreak") as? Int {
            prefs.sessionsBeforeLongBreak = max(1, sessions)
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
