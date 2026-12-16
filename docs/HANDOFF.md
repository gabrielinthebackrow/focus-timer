# Orchestrator brief

You are the orchestrator for FocusTimer. The spec is `docs/PRD.md` (read it in full first).
Project root: `~/Downloads/focus-timer` (git repo, branch `main`, no remote yet).
Time budget: about 1.5 h of wall time. Keep it lean: no extras beyond the PRD.

## Rules

- Do all development work through the `workflow` tool (load the `pi-extensible-workflows` skill first).
  Launch workflows in the foreground with no budget limits.
- Models (use exactly these strings, they are verified):
  - Developer agents: `agent(prompt, { role: "developer", model: "cliproxyapi/ocgo/deepseek-v4.1-flash:high" })`
  - Tests: `role: "tests-expert"` with its default model
  - Review: `role: "reviewer"` with its default model
  - You (the orchestrator) run on `cliproxyapi/claude-opus-5-5` with high thinking.
- DeepSeek v4.1 flash has a 16.4K max output. Give each developer agent a small, file-scoped task and paste the relevant
  PRD sections into its prompt. The developer role carries TypeScript skills; tell it the project is Swift 6 / SwiftPM.
- Parallel agents must own disjoint files, or work in separate `withWorktree` scopes that you merge afterwards.
- Commit after each green phase with a clear message.

## Suggested plan

1. Scaffold (you or one developer): `Package.swift`, directory layout, `scripts/build.sh`, `Resources/Info.plist`, `.gitignore`.
   Gate: `swift build` passes.
2. Core (TDD): tests-expert writes the `FocusCoreTests` from PRD 3.4, then developer implements `FocusCore` until
   `swift test` is green. Fix loop max 3 attempts (the `tddDev` catalog function fits here).
3. Shell, in parallel with disjoint files:
   - A: `AppModel` + `MenuPanelView` + `FocusTimerApp` (menu bar label, panel, wake handling)
   - B: `OverlayController` + `OverlayView` (multi-screen gradient overlay, keys, sound loop)
   - C: `SettingsView` + `LaunchAtLogin` + `Preferences` persistence
   Then a single integration pass. Gate: `scripts/build.sh` passes.
4. Icon: generate a 1024x1024 macOS-style app icon (minimal, focus/timer theme) with the image_generation tool,
   save it as `Resources/AppIcon.png`, and run `scripts/make-icon.sh`.
5. Review: reviewer on the full diff against the PRD. Developer fixes high/medium findings. Max 2 rounds.
6. Self-verify on the machine: `scripts/install.sh`, launch it, check the menu bar label, and trigger a short timer to check that
   the overlay appears (take a `screencapture` and inspect it with view_image). Check that the sound toggle and the Pomodoro flow work
   with 1-minute durations.
7. HUMAN GATE: stop, and ask the user to test acceptance items 3-7 of PRD section 4. Report exactly what you verified and what you did not.
   Do not publish anything before the user approves.
8. After approval: `gh repo create gabrielinthebackrow/focus-timer --public --source . --push`, add the README screenshot,
   and create GitHub Release v1.0.0 with a zipped `FocusTimer.app`.
   Clean up any temp files in /tmp.
