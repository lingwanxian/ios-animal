import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        GeometryReader { proxy in
            let maxCardWidth: CGFloat = 430
            let cardWidth = min(maxCardWidth, proxy.size.width - 20)
            let targetHeight = min(proxy.size.height - 20, max(cardWidth * 2.02, 620))

            ZStack {
                background

                VStack(spacing: 0) {
                    Group {
                        switch appState.route {
                        case .login:
                            LoginView()
                        case .animalSelection:
                            AnimalSelectionView()
                        case .main:
                            MainHomeView()
                        }
                    }
                    .frame(width: cardWidth, height: targetHeight)
                    .background(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .overlay(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .stroke(Color.white.opacity(0.7), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.14), radius: 20, x: 0, y: 10)
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.93, green: 0.98, blue: 1.0),
                    Color(red: 1.0, green: 0.96, blue: 0.91),
                    Color(red: 0.98, green: 0.93, blue: 0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.white.opacity(0.35))
                .frame(width: 280, height: 280)
                .offset(x: -120, y: -220)

            RoundedRectangle(cornerRadius: 80, style: .continuous)
                .fill(Color.white.opacity(0.22))
                .frame(width: 260, height: 180)
                .rotationEffect(.degrees(-22))
                .offset(x: 130, y: 240)
        }
    }
}
