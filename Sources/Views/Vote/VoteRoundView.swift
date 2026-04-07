import SwiftUI
import UIKit

// MARK: - Vote Round View

struct VoteRoundView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let roundId: UUID

    @State private var currentCardIndex = 0
    @State private var votes: [UUID: Bool] = [:] // tileId -> true = into it, false = pass
    @State private var dragOffset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var opacity: Double = 1
    @State private var voteQuestion: String = "Which one are you into?"

    private let dragThreshold: CGFloat = 120
    private let impactFeedback = UIImpactFeedbackGenerator(style: .medium)

    private var voteTiles: [Tile] {
        // Use tiles from the store that are part of this vote
        // For now, use all active tiles
        store.currentTiles.filter { $0.status == .active }
    }

    var body: some View {
        ZStack {
            Color.dropBackground
                .ignoresSafeArea()

            VStack(spacing: DropSpacing.xl) {
                // Header
                VStack(spacing: DropSpacing.md) {
                    HStack {
                        Spacer()
                        Text(voteQuestion)
                            .font(.dropTitle2)
                            .foregroundColor(.dropTextPrimary)
                            .multilineTextAlignment(.center)
                        Spacer()
                    }
                    .overlay(alignment: .trailing) {
                        Button(action: { dismiss() }) {
                            Image("icon-xmark")
                                .renderingMode(.template)
                                .resizable()
                                .frame(width: 12, height: 12)
                                .foregroundColor(.dropTextSecondary)
                                .frame(width: 32, height: 32)
                                .background(Color.dropSurface)
                                .clipShape(Circle())
                                .dropShadow(.sm)
                        }
                    }

                    // Progress
                    VoteProgressBar(
                        current: currentCardIndex,
                        total: voteTiles.count
                    )

                    // Vote count
                    Text("\(currentCardIndex) of \(voteTiles.count) voted")
                        .font(.dropCaption1)
                        .foregroundColor(.dropTextSecondary)
                }
                .padding(.horizontal, DropSpacing.screenMargin)

                // Card stack
                ZStack {
                    if currentCardIndex + 2 < voteTiles.count {
                        VoteCardView(tile: voteTiles[currentCardIndex + 2])
                            .offset(x: 8, y: 8)
                            .rotationEffect(.degrees(-2))
                            .scaleEffect(0.94)
                            .opacity(0.5)
                    }

                    if currentCardIndex + 1 < voteTiles.count {
                        VoteCardView(tile: voteTiles[currentCardIndex + 1])
                            .offset(x: 4, y: 4)
                            .rotationEffect(.degrees(2))
                            .scaleEffect(0.97)
                            .opacity(0.7)
                    }

                    if currentCardIndex < voteTiles.count {
                        VoteCardView(tile: voteTiles[currentCardIndex])
                            .offset(dragOffset)
                            .rotationEffect(.degrees(rotation))
                            .opacity(opacity)
                            .overlay(alignment: .top) {
                                HStack {
                                    // Pass label (left swipe)
                                    Text("PASS")
                                        .font(.system(size: 28, weight: .heavy))
                                        .foregroundColor(.red)
                                        .padding(12)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color.red, lineWidth: 3)
                                        )
                                        .rotationEffect(.degrees(-15))
                                        .opacity(dragOffset.width < -40 ? min(Double(-dragOffset.width - 40) / 80, 1) : 0)

                                    Spacer()

                                    // Into it label (right swipe)
                                    Text("INTO IT")
                                        .font(.system(size: 28, weight: .heavy))
                                        .foregroundColor(.green)
                                        .padding(12)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color.green, lineWidth: 3)
                                        )
                                        .rotationEffect(.degrees(15))
                                        .opacity(dragOffset.width > 40 ? min(Double(dragOffset.width - 40) / 80, 1) : 0)
                                }
                                .padding(.horizontal, 24)
                                .padding(.top, 24)
                            }
                            .gesture(
                                DragGesture()
                                    .onChanged(handleDragChanged)
                                    .onEnded(handleDragEnded)
                            )
                    } else {
                        // All voted — show results summary
                        VoteCompleteView(
                            votes: votes,
                            tiles: voteTiles,
                            onDone: { dismiss() }
                        )
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, DropSpacing.screenMargin)

                // Action buttons
                if currentCardIndex < voteTiles.count {
                    HStack(spacing: DropSpacing.md) {
                        Button(action: handlePass) {
                            Text("Pass")
                                .font(.dropBody)
                                .foregroundColor(.dropTextPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.dropSurface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 28)
                                        .stroke(Color.dropDivider, lineWidth: 1.5)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 28))
                        }

                        Button(action: handleIntoIt) {
                            Text("Into it")
                                .font(.dropBody)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(LinearGradient.dropPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 28))
                                .dropShadow(.md)
                        }
                    }
                    .padding(.horizontal, DropSpacing.screenMargin)
                    .padding(.bottom, DropSpacing.xl)
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            impactFeedback.prepare()
        }
    }

    // MARK: - Drag Handlers

    private func handleDragChanged(_ value: DragGesture.Value) {
        dragOffset = value.translation
        let maxRotation: Double = 15
        rotation = Double(value.translation.width / 400) * maxRotation
    }

    private func handleDragEnded(_ value: DragGesture.Value) {
        let horizontalDrag = value.translation.width

        if abs(horizontalDrag) > dragThreshold {
            let isIntoIt = horizontalDrag > 0
            let direction: CGFloat = isIntoIt ? 1 : -1

            if currentCardIndex < voteTiles.count {
                votes[voteTiles[currentCardIndex].id] = isIntoIt
            }

            impactFeedback.impactOccurred()

            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                dragOffset = CGSize(width: direction * 400, height: value.translation.height)
                rotation = Double(direction) * 25
                opacity = 0
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                showNextCard()
            }
        } else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                dragOffset = .zero
                rotation = 0
                opacity = 1
            }
        }
    }

    private func handlePass() {
        if currentCardIndex < voteTiles.count {
            votes[voteTiles[currentCardIndex].id] = false
        }

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            dragOffset = CGSize(width: -400, height: -50)
            rotation = -25
            opacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            showNextCard()
        }
    }

    private func handleIntoIt() {
        if currentCardIndex < voteTiles.count {
            votes[voteTiles[currentCardIndex].id] = true
        }

        impactFeedback.impactOccurred()

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            dragOffset = CGSize(width: 400, height: -50)
            rotation = 25
            opacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            showNextCard()
        }
    }

    private func showNextCard() {
        currentCardIndex += 1
        dragOffset = .zero
        rotation = 0
        opacity = 1
    }
}

// MARK: - Vote Card View (uses AI images)

private struct VoteCardView: View {
    let tile: Tile

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottomLeading) {
                AIImageView(
                    prompt: "Beautiful photograph of \(tile.title), editorial travel photography, vibrant colors, high quality",
                    cacheKey: "vote-\(tile.id.uuidString)"
                )
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()

                // Gradient overlay
                LinearGradient(
                    colors: [Color.black.opacity(0), Color.black.opacity(0.7)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                // Info
                VStack(alignment: .leading, spacing: 6) {
                    Text(tile.title)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)

                    if let category = tile.category {
                        Text(category)
                            .font(.system(size: 15))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.2))
                            .clipShape(Capsule())
                    }

                    if let desc = tile.description {
                        Text(desc)
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.7))
                            .lineLimit(2)
                    }
                }
                .padding(DropSpacing.xl)
            }
            .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))
            .dropShadow(.xl)
        }
    }
}

// MARK: - Vote Progress Bar

private struct VoteProgressBar: View {
    let current: Int
    let total: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.dropDivider)

                RoundedRectangle(cornerRadius: 2)
                    .fill(LinearGradient.dropPrimary)
                    .frame(width: total > 0 ? geo.size.width * CGFloat(current) / CGFloat(total) : 0)
                    .animation(.spring(response: 0.4), value: current)
            }
        }
        .frame(height: 4)
    }
}

// MARK: - Vote Complete View

private struct VoteCompleteView: View {
    let votes: [UUID: Bool]
    let tiles: [Tile]
    let onDone: () -> Void

    private var intoItTiles: [Tile] {
        tiles.filter { votes[$0.id] == true }
    }

    private var passedTiles: [Tile] {
        tiles.filter { votes[$0.id] == false }
    }

    var body: some View {
        VStack(spacing: DropSpacing.xl) {
            Spacer()

            Text("You're done!")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.dropTextPrimary)

            Text("\(intoItTiles.count) spots you're into")
                .font(.dropBody)
                .foregroundColor(.dropTextSecondary)

            // Into it tiles
            if !intoItTiles.isEmpty {
                VStack(spacing: 8) {
                    ForEach(intoItTiles) { tile in
                        HStack(spacing: 12) {
                            AIImageView(
                                prompt: "A single \(tile.title) object, product photography",
                                cacheKey: "tile-\(tile.id.uuidString)"
                            )
                            .frame(width: 40, height: 40)
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                            Text(tile.title)
                                .font(.dropBody)
                                .foregroundColor(.dropTextPrimary)

                            Spacer()

                            Image("icon-heart")
                                .renderingMode(.template)
                                .resizable()
                                .frame(width: 16, height: 16)
                                .foregroundColor(.dropAccentSolid)
                        }
                        .padding(12)
                        .background(Color.dropSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.horizontal, DropSpacing.screenMargin)
            }

            Spacer()

            Button(action: onDone) {
                Text("Done")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(LinearGradient.dropPrimary)
                    .clipShape(Capsule())
            }
            .padding(.horizontal, DropSpacing.screenMargin)
            .padding(.bottom, DropSpacing.xl)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        VoteRoundView(roundId: UUID())
            .environment(AppRouter())
            .environment(PaletteStore())
    }
}
