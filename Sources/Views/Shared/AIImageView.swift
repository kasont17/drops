import SwiftUI

/// A view that displays an AI-generated image based on a text prompt.
/// Uses the APE gpt-image-1 API, caches results to disk.
struct AIImageView: View {
    let prompt: String
    let cacheKey: String

    @State private var loadedImage: UIImage?
    @State private var isLoading = true

    private let ai = AIService.shared

    init(prompt: String, cacheKey: String? = nil) {
        self.prompt = prompt
        self.cacheKey = cacheKey ?? prompt
    }

    var body: some View {
        Group {
            if let loadedImage {
                Image(uiImage: loadedImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if isLoading {
                shimmerView
            } else {
                placeholderView
            }
        }
        .task {
            guard loadedImage == nil else { return }

            if let urlString = await ai.cachedImageURL(for: cacheKey, prompt: prompt) {
                if let image = await loadImage(from: urlString) {
                    withAnimation(.easeIn(duration: 0.3)) {
                        loadedImage = image
                    }
                    isLoading = false
                    return
                }
            }
            isLoading = false
        }
    }

    private func loadImage(from urlString: String) async -> UIImage? {
        guard let url = URL(string: urlString) else { return nil }

        // Local file URL (from base64 API response saved to disk)
        if url.isFileURL {
            if let data = try? Data(contentsOf: url) {
                return UIImage(data: data)
            }
            return nil
        }

        // Remote URL
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return UIImage(data: data)
        } catch {
            return nil
        }
    }

    private var shimmerView: some View {
        Rectangle()
            .fill(Color.dropDivider.opacity(0.15))
            .overlay(
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, Color.white.opacity(0.4), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
    }

    private var placeholderView: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.dropDivider.opacity(0.15), Color.dropDivider.opacity(0.25)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                Image(systemName: "photo")
                    .font(.system(size: 20))
                    .foregroundColor(.dropTextSecondary.opacity(0.3))
            )
    }
}
