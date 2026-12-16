import AppKit
import FocusCore
import Observation
import SwiftUI

@Observable
private final class CustomMinutes {
    var text = "25"

    var minutes: Int? {
        guard let value = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              AppModel.customMinutesRange.contains(value) else { return nil }
        return value
    }
}

struct MenuPanelView: View {
    let model: AppModel
    let closePanel: () -> Void

    private let customMinutes = CustomMinutes()

    var body: some View {
        @Bindable var customMinutes = customMinutes

        VStack(spacing: 16) {
            if model.engine.state == .idle {
                header
            }
            hero
            if model.mode == .pomodoro {
                cycleDots
            }
            controls(customText: $customMinutes.text)
            footer
        }
        .padding(18)
        .frame(width: 300)
    }

    private var header: some View {
        Picker("Mode", selection: Binding(
            get: { model.mode },
            set: { model.setMode($0) }
        )) {
            Text("Timer").tag(AppModel.Mode.single)
            Text("Pomodoro").tag(AppModel.Mode.pomodoro)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .disabled(model.engine.state != .idle)
        .frame(maxWidth: .infinity)
    }

    private var hero: some View {
        ZStack {
            Circle()
                .stroke(.primary.opacity(0.12), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(.tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.25), value: progress)

            VStack(spacing: 2) {
                Text(clockText)
                    .font(.system(size: 44, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.2), value: clockText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if let caption {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 168, height: 168)
        .frame(maxWidth: .infinity)
    }

    private var cycleDots: some View {
        let total = model.cycle.sessionsBeforeLongBreak
        return HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { index in
                dot(at: index)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus \(model.cycle.focusIndex) of \(total)")
    }

    @ViewBuilder
    private func dot(at index: Int) -> some View {
        let completed = model.cycle.completedFocusSessions
        let isCurrent = model.cycle.phase == .focus && model.engine.isActive && index == completed
        if index < completed {
            Circle()
                .fill(.tint)
                .frame(width: 7, height: 7)
        } else if isCurrent {
            Circle()
                .stroke(.tint, lineWidth: 1.5)
                .frame(width: 7, height: 7)
        } else {
            Circle()
                .fill(.primary.opacity(0.15))
                .frame(width: 7, height: 7)
        }
    }

    @ViewBuilder
    private func controls(customText: Binding<String>) -> some View {
        if model.engine.isActive {
            activeControls
        } else if model.engine.state == .idle && model.mode == .single {
            singleIdleControls(customText: customText)
        } else if model.engine.state == .idle {
            pomodoroStartButton
        }
    }

    private func singleIdleControls(customText: Binding<String>) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(Array(model.preferences.presets.enumerated()), id: \.offset) { _, minutes in
                    Button("\(minutes)m") {
                        model.startSingle(minutes: minutes)
                    }
                    .glassCapsuleButton()
                }
            }

            HStack(spacing: 8) {
                TextField("Minutes", text: customText)
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.center)
                    .frame(width: 56)
                    .accessibilityLabel("Custom minutes")
                Text("min")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button {
                    if let minutes = customMinutes.minutes {
                        model.startSingle(minutes: minutes)
                    }
                } label: {
                    Label("Start", systemImage: "play.fill")
                }
                .prominentCapsuleButton()
                .controlSize(.large)
                .disabled(customMinutes.minutes == nil)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var pomodoroStartButton: some View {
        Button {
            model.startFocus()
        } label: {
            Label("Start focus", systemImage: "play.fill")
                .frame(maxWidth: .infinity)
        }
        .prominentCapsuleButton()
        .controlSize(.large)
    }

    private var activeControls: some View {
        let resume = model.engine.isPaused
        return HStack(spacing: 16) {
            Button {
                model.stop()
            } label: {
                Image(systemName: "stop.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .circularGlassIcon()
            .help("Stop")
            .accessibilityLabel("Stop")

            Button {
                model.togglePause()
            } label: {
                Image(systemName: resume ? "play.fill" : "pause.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .prominentCircleButton()
            .help(resume ? "Resume" : "Pause")
            .accessibilityLabel(resume ? "Resume" : "Pause")

            Button {
                model.addFiveMinutes()
            } label: {
                Text("+5")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .circularGlassIcon()
            .help("Add 5 minutes")
            .accessibilityLabel("Add 5 minutes")
        }
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        HStack {
            Button {
                closePanel()
                NSApp.activate(ignoringOtherApps: true)
                SettingsWindowController.shared.show(preferences: Binding(
                    get: { model.preferences },
                    set: { model.preferences = $0 }
                ))
            } label: {
                Image(systemName: "gearshape")
            }
            .help("Settings")
            .accessibilityLabel("Settings")

            Spacer()

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .help("Quit")
            .accessibilityLabel("Quit")
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.secondary)
    }

    private var clockText: String {
        if model.engine.isActive {
            return TimeFormat.clock(model.engine.remaining(at: model.now))
        }
        if model.engine.state == .finished {
            return "00:00"
        }
        if model.mode == .single {
            let minutes = customMinutes.minutes ?? 25
            return TimeFormat.clock(TimeInterval(minutes * 60))
        }
        return TimeFormat.clock(model.preferences.duration(of: model.cycle.phase))
    }

    private var progress: CGFloat {
        if model.engine.state == .finished { return 0 }
        guard model.engine.isActive, model.engine.sessionLength > 0 else { return 1 }
        let ratio = model.engine.remaining(at: model.now) / model.engine.sessionLength
        return CGFloat(min(max(ratio, 0), 1))
    }

    private var caption: String? {
        guard model.engine.isActive else { return nil }
        if model.engine.isPaused { return "Paused" }
        if model.activeIsPomodoro {
            switch model.cycle.phase {
            case .focus: return "Focus"
            case .shortBreak: return "Short break"
            case .longBreak: return "Long break"
            }
        }
        return "Timer"
    }
}

private struct GlassCapsuleButton: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
        } else {
            content
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
    }
}

private struct ProminentCapsuleButton: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
        } else {
            content
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
        }
    }
}

private struct ProminentCircleButton: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .glassEffect(.regular.tint(.accentColor).interactive(), in: .circle)
        } else {
            content
                .background(Circle().fill(Color.accentColor))
        }
    }
}

private struct CircularGlassIcon: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(.primary.opacity(0.12), lineWidth: 1))
        }
    }
}

private extension View {
    func glassCapsuleButton() -> some View {
        modifier(GlassCapsuleButton())
    }

    func prominentCapsuleButton() -> some View {
        modifier(ProminentCapsuleButton())
    }

    func prominentCircleButton() -> some View {
        modifier(ProminentCircleButton())
    }

    func circularGlassIcon() -> some View {
        modifier(CircularGlassIcon())
    }
}
