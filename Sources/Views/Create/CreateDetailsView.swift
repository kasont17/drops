import SwiftUI
import UIKit

struct CreateDetailsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    let paletteTitle: String
    let startDate: Date
    let endDate: Date

    @State private var vibes: [VibeCard] = []
    @State private var isLoading = true
    @State private var currentIndex = 0
    @State private var selectedVibes: [String] = []
    @State private var dragOffset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var cardOpacity: Double = 1

    private let maxCards = 5
    private let dragThreshold: CGFloat = 120
    private let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
    private let ai = AIService.shared

    private var isDone: Bool {
        currentIndex >= vibes.count || currentIndex >= maxCards
    }

    var body: some View {
        ZStack {
            Color.dropBackground.ignoresSafeArea()

            // Full-screen rotating gradient border (when loading)
            if isLoading {
                AIThinkingFrameView()
                    .ignoresSafeArea()
            }

            if isLoading {
                // Loading state — Ben centered on screen, back button only (no Skip)
                VStack(spacing: 0) {
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image("icon-arrow-left")
                                .renderingMode(.template)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 24, height: 24)
                                .foregroundColor(.dropTextPrimary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        Spacer()
                    }
                    .padding(.top, DropSpacing.sm)
                    .padding(.horizontal, 20)

                    Spacer()

                    VStack(spacing: 16) {
                        BenAvatar(size: 56)

                        VStack(spacing: 8) {
                            Text("Ben, your AI agent")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color(hex: "AEAEAE"))

                            Text("is getting inspired...")
                                .font(.system(size: 22, weight: .medium))
                                .foregroundColor(.dropTextPrimary)

                            Text("\"\(paletteTitle)\"")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(Color(hex: "AEAEAE"))
                                .padding(.top, 4)
                        }
                    }
                    .multilineTextAlignment(.center)

                    Spacer()
                }
            } else {
                // Cards state — Back + Skip, cards, helper text
                VStack(spacing: 0) {
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image("icon-arrow-left")
                                .renderingMode(.template)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 24, height: 24)
                                .foregroundColor(.dropTextPrimary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        Spacer()

                        if !isDone {
                            Button {
                                handleContinue()
                            } label: {
                                Text("Skip")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(Color(hex: "AEAEAE"))
                            }
                        }
                    }
                    .padding(.top, DropSpacing.sm)
                    .padding(.horizontal, 20)

                    Spacer()
                        .frame(height: 32)

                    if !isDone {
                        Text("What calls out to you?")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(Color(hex: "AEAEAE"))
                    }

                    Spacer()

                    if !isDone {
                        StackedVibeCards(
                            vibes: vibes,
                            currentIndex: currentIndex,
                            maxCards: maxCards,
                            dragOffset: dragOffset,
                            rotation: rotation,
                            cardOpacity: cardOpacity
                        )
                        .gesture(
                            DragGesture()
                                .onChanged(handleDragChanged)
                                .onEnded(handleDragEnded)
                        )
                        .padding(.horizontal, 28)
                    }

                    Spacer()

                    if !isDone {
                        Text("Swipe right on what fits")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundColor(Color(hex: "AEAEAE"))
                            .padding(.bottom, 60)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            impactFeedback.prepare()
            generateVibes()
        }
    }

    // MARK: - AI Vibe Generation

    private func generateVibes() {
        Task {
            do {
                let results = try await ai.generateTasteSignals(
                    planTitle: paletteTitle,
                    startDate: startDate,
                    endDate: endDate
                )

                if !results.isEmpty {
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.3)) {
                            vibes = results.prefix(maxCards).enumerated().map { idx, r in
                                return VibeCard(
                                    statement: r.statement,
                                    accentColor: vibeColor(for: idx)
                                )
                            }
                            isLoading = false
                        }
                    }
                    return
                }
            } catch {
                print("[CreateDetails] AI vibe generation failed: \(error)")
            }

            // Fallback
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.3)) {
                    vibes = fallbackVibes()
                    isLoading = false
                }
            }
        }
    }

    private func fallbackVibes() -> [VibeCard] {
        let colors = (0..<5).map { vibeColor(for: $0) }
        return [
            VibeCard(statement: "Go big or go home", accentColor: colors[0]),
            VibeCard(statement: "Spontaneity is non-negotiable", accentColor: colors[1]),
            VibeCard(statement: "Details matter more than the big picture", accentColor: colors[2]),
            VibeCard(statement: "Keep it intimate, small group only", accentColor: colors[3]),
            VibeCard(statement: "Vibes over logistics", accentColor: colors[4]),
        ]
    }

    private func vibeColor(for index: Int) -> Color {
        let colors: [Color] = [
            Color(hex: "FFE156"),  // warm yellow
            Color(hex: "FF6B6B"),  // coral red
            Color(hex: "C3F73A"),  // lime green
            Color(hex: "7B61FF"),  // electric purple
            Color(hex: "45CAFF"),  // sky blue
        ]
        return colors[index % colors.count]
    }

    // MARK: - Drag Handlers

    private func handleDragChanged(_ value: DragGesture.Value) {
        dragOffset = value.translation
        rotation = Double(value.translation.width / 400) * 15
        if abs(value.translation.width) > dragThreshold {
            impactFeedback.impactOccurred()
        }
    }

    private func handleDragEnded(_ value: DragGesture.Value) {
        if value.translation.width > dragThreshold {
            animateCardOff(direction: 1, liked: true)
        } else if value.translation.width < -dragThreshold {
            animateCardOff(direction: -1, liked: false)
        } else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                dragOffset = .zero
                rotation = 0
                cardOpacity = 1
            }
        }
    }

    private func animateCardOff(direction: CGFloat, liked: Bool) {
        if liked {
            selectedVibes.append(vibes[currentIndex].statement)
        }

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            dragOffset = CGSize(width: direction * 400, height: -50)
            rotation = Double(direction) * 25
            cardOpacity = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            currentIndex += 1
            dragOffset = .zero
            rotation = 0
            cardOpacity = 1

            // When done, skip confirmation and go straight to next step
            if isDone {
                handleContinue()
            }
        }
    }

    private func handleContinue() {
        let vibeString = selectedVibes.joined(separator: ", ")
        router.navigate(to: .createInvite(
            title: paletteTitle,
            startDate: startDate,
            endDate: endDate,
            details: vibeString
        ))
    }
}

// MARK: - AI Thinking Frame (full-screen rotating gradient around edges)

struct AIThinkingFrameView: View {
    @State private var rotation: Double = 0
    @State private var strobeOpacity: Double = 0.6

    private let gradientColors: [Color] = [
        Color(hex: "7B61FF"),
        Color(hex: "1D6EE9"),
        Color(hex: "43e97b"),
        Color(hex: "4facfe"),
        Color(hex: "FF6B9D"),
        Color(hex: "7B61FF"),
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Outer glow (blurred) — strobing
                RoundedRectangle(cornerRadius: 0)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: gradientColors),
                            center: .center,
                            angle: .degrees(rotation)
                        ),
                        lineWidth: 8
                    )
                    .blur(radius: 24)
                    .opacity(strobeOpacity)

                // Sharp border on screen edges — strobing
                RoundedRectangle(cornerRadius: 0)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: gradientColors),
                            center: .center,
                            angle: .degrees(rotation)
                        ),
                        lineWidth: 3
                    )
                    .opacity(strobeOpacity)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                strobeOpacity = 1.0
            }
        }
    }
}

// MARK: - Vibe Card Model

struct VibeCard {
    let statement: String
    let accentColor: Color   // tint color for gradient
}

// MARK: - Vibe Card View (light gradient: white top -> tinted bottom)

private struct VibeCardView: View {
    let vibe: VibeCard

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Statement
            Text(vibe.statement)
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(Color(hex: "1A1A2E"))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 28)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .frame(height: 360)
        .background(
            ZStack {
                Color.white
                LinearGradient(
                    colors: [Color.clear, vibe.accentColor.opacity(0.2)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.white.opacity(0.6), lineWidth: 1)
        )
        .shadow(color: vibe.accentColor.opacity(0.2), radius: 20, y: 8)
    }
}

// MARK: - Stacked Card Container (shows behind-cards)

private struct StackedVibeCards: View {
    let vibes: [VibeCard]
    let currentIndex: Int
    let maxCards: Int
    let dragOffset: CGSize
    let rotation: Double
    let cardOpacity: Double

    var body: some View {
        let remaining = min(vibes.count, maxCards) - currentIndex

        ZStack {
            // Card behind #2 (furthest back) — peeks at top
            if remaining > 2, currentIndex + 2 < vibes.count {
                VibeCardView(vibe: vibes[currentIndex + 2])
                    .scaleEffect(0.92)
                    .rotationEffect(.degrees(-4))
                    .offset(y: -24)
            }

            // Card behind #1 — peeks at top
            if remaining > 1, currentIndex + 1 < vibes.count {
                VibeCardView(vibe: vibes[currentIndex + 1])
                    .scaleEffect(0.96)
                    .rotationEffect(.degrees(2.5))
                    .offset(y: -12)
            }

            // Front card (swipeable)
            if currentIndex < vibes.count {
                VibeCardView(vibe: vibes[currentIndex])
                    .offset(dragOffset)
                    .rotationEffect(.degrees(rotation))
                    .opacity(cardOpacity)
            }
        }
    }
}

// MARK: - Flow Layout (for wrapping vibes)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}
