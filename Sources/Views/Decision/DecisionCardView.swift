import SwiftUI
import UIKit

// MARK: - Decision Card View

struct DecisionCardView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store

    let decisionId: UUID

    @State private var showShareSheet = false

    private var winningTile: Tile? {
        // Find the winning tile from the store's current tiles
        store.currentTiles.first
    }

    private var palette: Palette? {
        store.currentPalette
    }

    var body: some View {
        ZStack {
            Color.dropBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: DropSpacing.xl) {
                    Spacer()
                        .frame(height: DropSpacing.xl)

                    // Main decision card
                    if let tile = winningTile {
                        DecisionTileCard(tile: tile, palette: palette)
                            .padding(.horizontal, DropSpacing.screenMargin)
                    }

                    // Bottom action buttons
                    VStack(spacing: DropSpacing.md) {
                        Button(action: { showShareSheet = true }) {
                            Text("Share")
                                .font(.dropBody)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(LinearGradient.dropPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: 28))
                                .dropShadow(.md)
                        }

                        Button(action: { router.goToRoot() }) {
                            Text("Back to Palette")
                                .font(.dropBody)
                                .foregroundColor(.dropTextSecondary)
                        }
                    }
                    .padding(.horizontal, DropSpacing.screenMargin)

                    // Watermark
                    HStack {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.dropTextSecondary.opacity(0.3))
                        Text("Drops")
                            .font(.dropBody)
                            .foregroundColor(.dropTextSecondary.opacity(0.3))
                    }
                    .padding(.top, DropSpacing.md)
                    .padding(.bottom, DropSpacing.xl)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(activityItems: ["Check out what we picked on Drops!"])
        }
    }
}

// MARK: - Decision Tile Card

private struct DecisionTileCard: View {
    let tile: Tile
    let palette: Palette?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Hero image (AI-generated)
            AIImageView(
                prompt: "Beautiful photograph of \(tile.title), editorial travel photography, vibrant colors, high quality",
                cacheKey: "decision-\(tile.id.uuidString)"
            )
            .frame(maxWidth: .infinity)
            .frame(height: 250)
            .clipShape(
                .rect(
                    topLeadingRadius: DropRadius.lg,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: DropRadius.lg
                )
            )

            // Card content
            VStack(alignment: .leading, spacing: DropSpacing.lg) {
                Text(tile.title)
                    .font(.dropTitle1)
                    .foregroundColor(.dropTextPrimary)

                // Tags from tile metadata
                HStack(spacing: 6) {
                    if let category = tile.category {
                        Text(category.capitalized)
                            .font(.dropCallout)
                            .foregroundColor(.dropTextSecondary)
                    }

                    if let location = tile.location {
                        if tile.category != nil {
                            Text("·")
                                .foregroundColor(.dropTextSecondary)
                        }
                        Text(location.address ?? "Pinned location")
                            .font(.dropCallout)
                            .foregroundColor(.dropTextSecondary)
                    }
                }

                Rectangle()
                    .fill(Color.dropDivider)
                    .frame(height: 1)
                    .padding(.vertical, DropSpacing.xs)

                // Description
                if let desc = tile.description {
                    Text(desc)
                        .font(.dropBody)
                        .foregroundColor(.dropTextSecondary)
                        .lineSpacing(4)
                }

                // Palette context
                if let palette = palette {
                    HStack(spacing: DropSpacing.sm) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 14))
                            .foregroundColor(.dropAccentSolid)

                        Text("Top pick for \(palette.title)")
                            .font(.dropCallout)
                            .foregroundColor(.dropTextPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(DropSpacing.md)
                    .background(Color.dropBackground)
                    .clipShape(RoundedRectangle(cornerRadius: DropRadius.sm))
                }
            }
            .padding(DropSpacing.xl)
        }
        .background(Color.dropSurface)
        .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))
        .dropShadow(.xl)
    }
}

// MARK: - Share Sheet

private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DecisionCardView(decisionId: UUID())
            .environment(AppRouter())
            .environment(PaletteStore())
    }
}
