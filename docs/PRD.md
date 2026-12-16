# FocusTimer - PRD / TDD

Personal macOS menu bar timer for focused study and research sessions. When a session ends, a full-screen
alert appears instead of a small notification. Public open-source repo, UI in English only.

## 1. Goals

- Countdown always visible in the menu bar.
- End of a session cannot go unnoticed: a full-screen overlay on every display, above every app.
- Two modes: Single timer and Pomodoro.
- Small, fast to build, no dependencies.

Non-goals (v1): statistics/history, notarization, iCloud sync, persisting a running timer across app quit,
Notification Center notifications, localization beyond English.

## 2. Functional requirements

### 2.1 Menu bar

- Idle: shows the app icon only (SF Symbol, e.g. `timer`).
- Running: shows the remaining time as `mm:ss`, or `h:mm:ss` when 1 hour or more remains.
  In Pomodoro mode it adds a phase prefix: `F 18:32` (focus), `B 03:10` (short break), `LB 12:00` (long break).
- Paused: the same text plus a pause marker, e.g. `|| 18:32`.
- Use a monospaced-digit font so the width does not jitter.

Clicking the menu bar item opens a panel (SwiftUI `MenuBarExtra` with `.window` style, or `NSStatusItem` plus an `NSPopover`) containing:

- Mode switch (Single timer / Pomodoro), shown only while idle.
- The hero: a large countdown with a circular progress ring.
- Single timer: preset buttons (default 25, 50 and 90 min, configurable) and a custom minutes field with a Start button.
- Pomodoro: Start focus button, plus cycle progress dots (filled for completed focus sessions, the current one outlined; accessibility label `Focus k of N`).
- While running: Pause/Resume, Stop, +5 min.
- Settings... and Quit.

### 2.2 Pomodoro

- Defaults: focus 25, short break 5, long break 15, long break after every 4 focus sessions. All are configurable.
- At the end of each phase the full-screen alert appears. The next phase never starts automatically.
- Alert actions in Pomodoro: `Start break` / `Start focus` (whichever comes next), `+5 min` (extends the phase that
  just ended), `Stop` (ends the cycle and resets the counter).
- Stop at any time resets the cycle.

### 2.3 Full-screen alert (core feature)

- One borderless window per connected display (`NSScreen.screens`). It covers the whole screen, including above
  the menu bar and the Dock.
- Window level `.screenSaver` (or higher). Collection behavior: `.canJoinAllSpaces`, `.fullScreenAuxiliary`, `.stationary`,
  `.ignoresCycle`. It must appear over other apps in native full-screen mode and on the current Space.
- Background: a vertical linear gradient. Black at about 85% opacity at the bottom edge, fading smoothly to fully transparent
  at the top edge. Window `isOpaque = false`, `backgroundColor = .clear`.
- Content centered on screen: a large title ("Time's up" / "Focus done" / "Break over"), the length of the ended
  session, and the action buttons. There is no plate; a soft text shadow keeps the text readable when the top of the
  screen is transparent.
- Buttons are capsules: primary filled white, secondary glass/translucent, with SF Symbols.
- Keyboard: Return = primary action (Single timer: Dismiss; Pomodoro: next phase). Esc = Dismiss/Stop.
  The app must activate (`NSApp.activate`) so the overlay gets key focus. Borderless windows need `canBecomeKey` overridden to true.
- A small keyboard hint sits under the buttons.
- Content enters with a fade plus a slight scale/offset animation after the 0.3 s window fade.
- Sound: a system sound (e.g. `NSSound(named: "Glass")`) plays when the alert appears and repeats every ~4 s
  until it is dismissed. A setting (default ON) turns it off.
- Fade in over ~0.3 s.
- If the Mac was asleep at the scheduled end, the alert appears immediately on wake.
- Closing the alert on any display closes it on all displays.

### 2.4 Settings window

A small standard window, opened from the panel. All values persist in `UserDefaults`:

- Sound on/off.
- Launch at login on/off (`SMAppService.mainApp`). Show the current status, including `requiresApproval`, with a hint
  to open System Settings > General > Login Items.
- Single timer presets (3 integers, minutes).
- Pomodoro durations: focus, short break, long break, and sessions before a long break.

### 2.5 App shell

- Bundle `FocusTimer.app`, bundle id `com.gabrielinthebackrow.focustimer`, `LSUIElement = YES` (no Dock icon,
  no app menu).
- Real app icon (`AppIcon.icns`) so it looks right in `/Applications`, the Apps / Launchpad view and Finder.
- Minimum macOS 14.
- English only.

## 3. Technical design

### 3.1 Toolchain constraints (verified on the dev machine)

- Only Command Line Tools are installed (no Xcode.app): Swift 6.4.4, macOS 27.3, arm64.
- No `.xcodeproj`, no `actool`. Use a SwiftPM package. `swift test` with Swift Testing (`import Testing`) works.
- The `.app` bundle is assembled by `scripts/build.sh`: `swift build -c release`, copy the binary into
  `FocusTimer.app/Contents/MacOS/`, write `Info.plist`, copy `AppIcon.icns` into `Resources/`, then
  `codesign --force --deep -s -` (ad-hoc).
- The icon is generated as a 1024x1024 PNG, kept in the repo at `Resources/AppIcon.png`, and converted to `.icns`
  with `sips` + `iconutil` by `scripts/make-icon.sh`. Commit the resulting `.icns` too.

### 3.2 Package layout

```
Package.swift                 # targets: FocusCore (library), FocusTimer (executable), FocusCoreTests
Sources/FocusCore/            # pure logic, no AppKit, fully unit tested
  TimerEngine.swift           # state machine: idle / running(endDate) / paused(remaining) / finished
  PomodoroCycle.swift         # phase sequencing: focus -> short break ... -> long break after N
  TimeFormat.swift            # mm:ss / h:mm:ss / phase prefix formatting
  Preferences.swift           # value type for settings + defaults (persistence injected)
Sources/FocusTimer/           # AppKit/SwiftUI shell
  FocusTimerApp.swift         # @main, MenuBarExtra + settings window
  AppModel.swift              # @Observable, owns engine + cycle, 1 s display tick, wake handling
  MenuPanelView.swift
  SettingsView.swift
  LaunchAtLogin.swift         # SMAppService wrapper
  OverlayController.swift     # one NSWindow per screen, show/hide, keyboard, sound loop
  OverlayView.swift           # SwiftUI gradient + centered content
Tests/FocusCoreTests/
Resources/AppIcon.png, Resources/AppIcon.icns, Resources/Info.plist
scripts/build.sh, scripts/make-icon.sh, scripts/install.sh   # install.sh copies to /Applications and relaunches
README.md, LICENSE (MIT)
```

### 3.3 Timing model

- Source of truth is an absolute `endDate`, never a decrementing counter. Remaining time = `endDate - now`.
- `TimerEngine` takes a clock (`() -> Date`) so tests can drive time.
- Pause stores `remaining`. Resume sets `endDate = now + remaining`. `+5 min` adds 300 s to `endDate` (or to `remaining` if paused).
- The shell runs a 1 s `Timer` (common run loop mode) to refresh the label and calls `engine.tick(now)`.
  `tick` moves the state to `finished` when `now >= endDate`, exactly once.
- On `NSWorkspace.didWakeNotification`, call `tick` immediately so an overdue end fires on wake.
- Optional: schedule a precise one-shot `DispatchSourceTimer` at `endDate` so the alert is not up to 1 s late.

### 3.4 Tests (FocusCore only, Swift Testing)

Cover at minimum:
- start / pause / resume / stop / +5 min, both running and paused;
- finished fires exactly once, including when `now` jumps far past `endDate` (sleep);
- Pomodoro sequence with N=4: F B F B F B F LB F ..., the +5 min extension, and Stop resetting the counter;
- formatting: 0:00 edges, 59:59, 1:00:00, phase prefixes, paused marker.

The UI and overlay are verified by building, launching and inspecting them on the real machine (see 4).

### 3.5 Known pitfalls to handle

- Opening a SwiftUI `Settings` scene from an `LSUIElement` app is unreliable. Prefer a plain `Window` scene opened via
  `openWindow`, or an `NSWindow` with an `NSHostingController`, and call `NSApp.activate()` first.
- `SMAppService.mainApp.register()` only behaves correctly when the app runs from `/Applications`. Test it after `install.sh`.
- Borderless overlay windows do not become key unless subclassed (`canBecomeKey = true`).
- React to `NSApplication.didChangeScreenParametersNotification` while the overlay is visible.

## 4. Acceptance checklist

1. `swift test` passes.
2. `scripts/build.sh && scripts/install.sh` produces `/Applications/FocusTimer.app`. It launches with no Dock icon,
   and the icon appears in the menu bar.
3. Start a 1-minute custom timer: the menu bar counts down, and at 0:00 the gradient overlay appears on every display with
   centered content, the sound repeats, and Return/Esc/buttons dismiss it.
4. Sound OFF in Settings: the overlay is silent.
5. Pomodoro with 1-minute test durations: phase prefix, cycle dots and alert buttons behave as in 2.2.
6. Launch-at-login toggle registers (check System Settings > Login Items).
7. App icon visible in Finder `/Applications` and the Apps / Launchpad view.
8. Human gate: the user confirms 3-7 on their machine.
9. After the gate: public GitHub repo `gabrielinthebackrow/focus-timer`, MIT, README with screenshot + build/install
   instructions + Gatekeeper note (unsigned: right click > Open, or `xattr -dr com.apple.quarantine`),
   GitHub Release v1.0.0 with a zipped ad-hoc signed `FocusTimer.app`.

## 5. v1.0.0 redesign notes

- Modern macOS 26/27 look.
- Liquid Glass (`.glassEffect`, `.glass` / `.glassProminent`) behind `if #available(macOS 26, *)`, with material or bordered fallbacks on macOS 14-15.
- Overlay plate removed.
- Panel ring, cycle dots and icon buttons.
- Settings is a grouped `Form` with helper text.
- No behavior changes, `FocusCore` untouched.
