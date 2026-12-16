# FocusTimer

<img src="Resources/AppIcon.png" width="128" alt="FocusTimer icon">

A personal macOS menu bar timer for focused study and research sessions; when a session ends, a full-screen alert appears on every display instead of a small notification.

## Screenshots

<img src="docs/images/overlay-pomodoro.png" width="100%" alt="End-of-session alert">

<table>
  <tr>
    <td align="center"><img src="docs/images/panel-timer-idle.png" width="260" alt="Single timer panel, idle"><br>Single timer, idle</td>
    <td align="center"><img src="docs/images/panel-timer-running.png" width="260" alt="Single timer panel, running"><br>Single timer, running</td>
    <td align="center"><img src="docs/images/panel-pomodoro-running.png" width="260" alt="Pomodoro panel, running"><br>Pomodoro, running</td>
  </tr>
</table>

## Features

- Countdown in the menu bar (`mm:ss`, phase prefixes `F` / `B` / `LB`, pause marker).
- Single timer with 3 configurable presets and custom minutes.
- Pomodoro with 25/5/15 defaults, a long break after 4 focus sessions, all configurable. The next phase never starts automatically. Cycle progress dots show where you are.
- Full-screen alert on every display, above full-screen apps, with a bottom-to-top gradient.
- Return and Esc keys, repeating sound (can be turned off), and the alert appears immediately on wake if the Mac slept through the end.
- Launch at login. No dependencies.

## Requirements

- macOS 14 or later.
- The release build is Apple Silicon (arm64).

## Install (release)

1. Download `FocusTimer-1.0.0.zip` from the [GitHub Releases page](https://github.com/gabrielinthebackrow/focus-timer/releases).
2. Unzip it and move `FocusTimer.app` to `/Applications`.

Gatekeeper note: the app is ad-hoc signed and not notarized, so macOS blocks the first launch.

- macOS 14: right click the app and choose Open.
- macOS 15 and later: open System Settings > Privacy & Security and click "Open Anyway".
- Or remove the quarantine flag:

```sh
xattr -dr com.apple.quarantine /Applications/FocusTimer.app
```

## Build from source

Requires a Swift 6 toolchain (Xcode or Command Line Tools).

```sh
swift test
scripts/build.sh
scripts/install.sh
```

- `scripts/build.sh` creates `build/FocusTimer.app`, ad-hoc signed.
- `scripts/install.sh` copies it to `/Applications` and launches it.
- `scripts/make-icon.sh` regenerates `Resources/AppIcon.icns` from `Resources/AppIcon.png`.

## Usage notes

- Return is the primary action (Dismiss / start next phase).
- Esc is Dismiss / Stop.
- `+5 min` extends the session that just ended.
- Closing the alert on one display closes it on all displays.
- Launch at login only works when the app runs from `/Applications`.

## Project layout

- `Sources/FocusCore`: pure logic, tested with Swift Testing.
- `Sources/FocusTimer`: AppKit/SwiftUI shell.
- `scripts`: build, install and icon generation.

See [docs/PRD.md](docs/PRD.md) for the spec.

## License

MIT, see [LICENSE](LICENSE).
