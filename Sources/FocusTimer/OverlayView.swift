import SwiftUI

struct OverlayView: View {
    let content: OverlayContent
    let perform: (OverlayAction) -> Void

    @StateObject private var animation = OverlayAnimationModel()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black.opacity(0.85), Color.black.opacity(0)],
                startPoint: .bottom,
                endPoint: .top
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(spacing: 12) {
                    Text(content.title)
                        .font(.system(size: 76, weight: .light, design: .rounded))
                        .tracking(-1.5)
                        .foregroundStyle(.white)
                    Text(content.detail)
                        .font(.title3)
                        .fontDesign(.rounded)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                .shadow(color: .black.opacity(0.6), radius: 18)

                HStack(spacing: 12) {
                    Button {
                        perform(content.primary)
                    } label: {
                        buttonLabel(for: content.primary)
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    if let extend = content.extend {
                        Button {
                            perform(extend)
                        } label: {
                            buttonLabel(for: extend)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }

                    if let cancel = content.cancel {
                        Button {
                            perform(cancel)
                        } label: {
                            buttonLabel(for: cancel)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }

                keyboardHint
            }
            .padding(40)
            .opacity(animation.isPresented ? 1 : 0)
            .scaleEffect(animation.isPresented ? 1 : 0.96)
            .offset(y: animation.isPresented ? 0 : 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                    animation.isPresented = true
                }
            }
        }
    }

    private var keyboardHint: some View {
        HStack(spacing: 16) {
            hintItem(key: "Return", title: content.primary.title)
            hintItem(key: "Esc", title: (content.cancel ?? content.primary).title)
        }
        .font(.caption)
        .fontDesign(.rounded)
        .foregroundStyle(.white.opacity(0.6))
        .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
        .shadow(color: .black.opacity(0.6), radius: 18)
    }

    private func hintItem(key: String, title: String) -> some View {
        HStack(spacing: 6) {
            Text(key)
                .fontWeight(.medium)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .overlay {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(.white.opacity(0.3), lineWidth: 1)
                }
            Text(title)
        }
    }

    @ViewBuilder
    private func buttonLabel(for action: OverlayAction) -> some View {
        if let symbol = symbolName(for: action.title) {
            Label(action.title, systemImage: symbol)
        } else {
            Text(action.title)
        }
    }

    private func symbolName(for title: String) -> String? {
        switch title {
        case "Start break", "Start focus":
            "play.fill"
        case "Dismiss":
            "checkmark"
        case "+5 min":
            "plus"
        case "Stop":
            "stop.fill"
        default:
            nil
        }
    }
}

private final class OverlayAnimationModel: ObservableObject {
    @Published var isPresented = false
}

private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(Color(white: 0.08))
            .padding(.horizontal, 22)
            .frame(height: 44)
            .background(Capsule().fill(.white))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(Capsule())
    }
}

private struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .frame(height: 44)
            .contentShape(Capsule())
            .modifier(GlassCapsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

private struct GlassCapsule: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(.ultraThinMaterial, in: Capsule())
                .environment(\.colorScheme, .dark)
        }
    }
}
