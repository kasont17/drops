import SwiftUI
import UIKit

// MARK: - Vote Result View

struct VoteResultView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store

    let roundId: UUID

    @State private var showConfetti = false
    private let successFeedback = UINotificationFeedbackGenerator()

    private var winnerTile: Tile? {
        store.currentTiles.first
    }

    var body: some View {
        ZStack {
            Color.dropBackground
                .ignoresSafeArea()

            VStack(spacing: DropSpacing.xl) {
                Spacer()
                    .frame(height: DropSpacing.xxxl)

                if showConfetti {
                    ConfettiView()
                        .frame(height: 200)
                        .allowsHitTesting(false)
                }

                // Title
                VStack(spacing: DropSpacing.md) {
                    Text("It's a match!")
                        .font(.dropDisplay)
                        .foregroundColor(.dropTextPrimary)
                        .multilineTextAlignment(.center)

                    Text("Everyone agreed on this one")
                        .font(.dropBody)
                        .foregroundColor(.dropTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, DropSpacing.screenMargin)

                Spacer()
                    .frame(height: DropSpacing.md)

                // Winner card
                if let tile = winnerTile {
                    WinnerCardView(tile: tile)
                        .frame(height: 400)
                        .padding(.horizontal, DropSpacing.screenMargin)
                }

                Spacer()

                // See Decision button
                Button(action: {
                    router.navigate(to: .decision(decisionId: UUID()))
                }) {
                    Text("See Decision")
                        .font(.dropBody)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(LinearGradient.dropPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .dropShadow(.md)
                }
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.bottom, DropSpacing.xl)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            successFeedback.notificationOccurred(.success)
            withAnimation(.easeOut(duration: 0.6)) {
                showConfetti = true
            }
        }
    }
}

// MARK: - Winner Card View

private struct WinnerCardView: View {
    let tile: Tile

    var body: some View {
        VStack(spacing: DropSpacing.lg) {
            AIImageView(
                prompt: "Beautiful photograph of \(tile.title), editorial travel photography, vibrant colors, high quality",
                cacheKey: "winner-\(tile.id.uuidString)"
            )
            .frame(maxWidth: .infinity)
            .frame(height: 300)
            .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))

            Text(tile.title)
                .font(.dropTitle1)
                .foregroundColor(.dropTextPrimary)
        }
        .dropShadow(.xl)
    }
}

// MARK: - Confetti View

private struct ConfettiView: View {
    private let particleCount = 25
    private let colors: [Color] = [
        Color(hex: "1D6EE9"),
        Color(hex: "7B61FF"),
        Color(hex: "FF6B9D")
    ]

    @State private var particles: [ConfettiParticle] = []

    var body: some View {
        ZStack {
            ForEach(particles) { particle in
                Rectangle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .rotationEffect(.degrees(particle.rotation))
                    .offset(x: particle.x, y: particle.y)
                    .opacity(particle.opacity)
            }
        }
        .onAppear {
            generateParticles()
            animateParticles()
        }
    }

    private func generateParticles() {
        let screenWidth: CGFloat = 400
        particles = (0..<particleCount).map { _ in
            ConfettiParticle(
                id: UUID(),
                x: CGFloat.random(in: -screenWidth/2...screenWidth/2),
                y: -100,
                size: CGFloat.random(in: 6...12),
                color: colors.randomElement() ?? colors[0],
                rotation: Double.random(in: 0...360),
                opacity: 1.0
            )
        }
    }

    private func animateParticles() {
        for index in particles.indices {
            let delay = Double.random(in: 0...0.3)
            let duration = Double.random(in: 1.5...2.5)
            let horizontalDrift = CGFloat.random(in: -50...50)

            withAnimation(
                .easeIn(duration: duration)
                .delay(delay)
            ) {
                particles[index].y = 400
                particles[index].x += horizontalDrift
                particles[index].rotation += Double.random(in: 180...540)
                particles[index].opacity = 0
            }
        }
    }
}

private struct ConfettiParticle: Identifiable {
    let id: UUID
    var x: CGFloat
    var y: CGFloat
    let size: CGFloat
    let color: Color
    var rotation: Double
    var opacity: Double
}

// MARK: - Preview

#Preview {
    NavigationStack {
        VoteResultView(roundId: UUID())
            .environment(AppRouter())
            .environment(PaletteStore())
    }
}
