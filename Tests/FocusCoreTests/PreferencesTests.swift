import Testing
import Foundation
@testable import FocusCore

final class MemoryStore: KeyValueStore {
    var values: [String: Any] = [:]
    func object(forKey defaultName: String) -> Any? { values[defaultName] }
    func set(_ value: Any?, forKey defaultName: String) { values[defaultName] = value }
}

@Suite struct PreferencesTests {
    @Test func defaults() {
        let prefs = Preferences()
        #expect(prefs.soundEnabled == true)
        #expect(prefs.presets == [25, 50, 90])
        #expect(prefs.focusMinutes == 25)
        #expect(prefs.shortBreakMinutes == 5)
        #expect(prefs.longBreakMinutes == 15)
        #expect(prefs.sessionsBeforeLongBreak == 4)
        #expect(Preferences.default == prefs)
    }

    @Test func durationOfPhaseIsMinutesInSeconds() {
        var prefs = Preferences()
        #expect(prefs.duration(of: .focus) == 1500)
        #expect(prefs.duration(of: .shortBreak) == 300)
        #expect(prefs.duration(of: .longBreak) == 900)
        prefs.focusMinutes = 30
        prefs.shortBreakMinutes = 7
        prefs.longBreakMinutes = 20
        #expect(prefs.duration(of: .focus) == 1800)
        #expect(prefs.duration(of: .shortBreak) == 420)
        #expect(prefs.duration(of: .longBreak) == 1200)
    }

    @Test func loadFromEmptyStoreGivesDefaults() {
        #expect(Preferences.load(from: MemoryStore()) == Preferences())
    }

    @Test func saveLoadRoundTrip() {
        var prefs = Preferences()
        prefs.soundEnabled = false
        prefs.presets = [10, 20, 30]
        prefs.focusMinutes = 40
        prefs.shortBreakMinutes = 8
        prefs.longBreakMinutes = 25
        prefs.sessionsBeforeLongBreak = 3

        let store = MemoryStore()
        prefs.save(to: store)
        #expect(Preferences.load(from: store) == prefs)
    }

    @Test func saveWritesDocumentedKeys() {
        let store = MemoryStore()
        Preferences().save(to: store)
        #expect(store.values["soundEnabled"] as? Bool == true)
        #expect(store.values["presets"] as? [Int] == [25, 50, 90])
        #expect(store.values["focusMinutes"] as? Int == 25)
        #expect(store.values["shortBreakMinutes"] as? Int == 5)
        #expect(store.values["longBreakMinutes"] as? Int == 15)
        #expect(store.values["sessionsBeforeLongBreak"] as? Int == 4)
    }

    @Test func missingKeysFallBackIndividually() {
        let store = MemoryStore()
        store.set(false, forKey: "soundEnabled")
        store.set(45, forKey: "focusMinutes")
        let prefs = Preferences.load(from: store)
        #expect(prefs.soundEnabled == false)
        #expect(prefs.focusMinutes == 45)
        #expect(prefs.presets == [25, 50, 90])
        #expect(prefs.shortBreakMinutes == 5)
        #expect(prefs.longBreakMinutes == 15)
        #expect(prefs.sessionsBeforeLongBreak == 4)
    }

    @Test(arguments: [0, -5])
    func nonPositiveValuesClampToOne(_ value: Int) {
        let store = MemoryStore()
        store.set(value, forKey: "focusMinutes")
        store.set(value, forKey: "shortBreakMinutes")
        store.set(value, forKey: "longBreakMinutes")
        store.set(value, forKey: "sessionsBeforeLongBreak")
        let prefs = Preferences.load(from: store)
        #expect(prefs.focusMinutes == 1)
        #expect(prefs.shortBreakMinutes == 1)
        #expect(prefs.longBreakMinutes == 1)
        #expect(prefs.sessionsBeforeLongBreak == 1)
    }

    @Test func loadedValuesAreClampedToAllowedRanges() {
        let store = MemoryStore()
        let huge = 200_000_000_000_000_000
        store.set(huge, forKey: "focusMinutes")
        store.set(huge, forKey: "shortBreakMinutes")
        store.set(huge, forKey: "longBreakMinutes")
        store.set(huge, forKey: "sessionsBeforeLongBreak")
        store.set([0, 601, huge], forKey: "presets")
        let prefs = Preferences.load(from: store)
        #expect(prefs.focusMinutes == 240)
        #expect(prefs.shortBreakMinutes == 120)
        #expect(prefs.longBreakMinutes == 240)
        #expect(prefs.sessionsBeforeLongBreak == 12)
        #expect(prefs.presets == [1, 600, 600])
        #expect(prefs.duration(of: .focus) == 14_400)
    }

    @Test func presetsAreTruncatedToThree() {
        let store = MemoryStore()
        store.set([10, 20, 30, 40, 50], forKey: "presets")
        #expect(Preferences.load(from: store).presets == [10, 20, 30])
    }

    @Test func shortPresetsArePaddedToThree() {
        let store = MemoryStore()
        store.set([10], forKey: "presets")
        let presets = Preferences.load(from: store).presets
        #expect(presets.count == 3)
        #expect(presets.first == 10)
    }

    @Test func emptyPresetsYieldThree() {
        let store = MemoryStore()
        store.set([Int](), forKey: "presets")
        #expect(Preferences.load(from: store).presets.count == 3)
    }

    @Test func userDefaultsConformsToKeyValueStore() {
        let suite = "FocusCoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var prefs = Preferences()
        prefs.focusMinutes = 33
        prefs.save(to: defaults)
        #expect(Preferences.load(from: defaults).focusMinutes == 33)
    }
}
