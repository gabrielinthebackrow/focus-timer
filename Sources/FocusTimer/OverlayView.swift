import SwiftUI

struct OverlayView: View {
    let content: OverlayContent
    let perform: (OverlayAction) -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black.opacity(0.85), Color.black.opacity(0)],
                startPoint: .bottom,
                endPoint: .top
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                Text(content.title)
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white)
                Text(content.detail)
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.8))

                HStack(spacing: 12) {
                    Button(content.primary.title) {
                        perform(content.primary)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    if let extend = content.extend {
                        Button(extend.title) {
                            perform(extend)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }

                    if let cancel = content.cancel {
                        Button(cancel.title) {
                            perform(cancel)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                }
                .padding(.top, 8)
            }
            .padding(40)
            .background {
                RoundedRectangle(cornerRadius: 24)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color.black.opacity(0.25))
                    }
            }
            .environment(\.colorScheme, .dark)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
