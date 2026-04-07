import SwiftUI

struct DropFAB<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
                .frame(width: 48, height: 48)
                .background(
                    ZStack {
                        // Gradient fill
                        LinearGradient(
                            colors: [Color(hex: "0050C8"), Color(hex: "1D6EE9")],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        // Inner highlight (grain effect)
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.6),
                                        Color.white.opacity(0.0)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3
                            )
                            .blur(radius: 2)
                            .padding(1)
                    }
                )
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color(hex: "0050C8"), lineWidth: 1)
                )
                // Blue glow shadow
                .shadow(color: Color(hex: "3163CF").opacity(0.4), radius: 12, x: 0, y: 0)
        }
    }
}

// MARK: - Convenience initializers

extension DropFAB where Label == DropFABIconLabel {
    init(icon: String, action: @escaping () -> Void) {
        self.action = action
        self.label = {
            DropFABIconLabel(icon: icon)
        }
    }
}

struct DropFABIconLabel: View {
    let icon: String

    var body: some View {
        Image(icon)
            .renderingMode(.template)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: 16, height: 16)
            .foregroundColor(.white)
    }
}

// MARK: - Text + Icon variant

extension DropFAB where Label == DropFABTextLabel {
    init(icon: String, text: String, action: @escaping () -> Void) {
        self.action = action
        self.label = {
            DropFABTextLabel(icon: icon, text: text)
        }
    }
}

struct DropFABTextLabel: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(icon)
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 16, height: 16)
            Text(text)
                .font(.dropCallout)
                .fontWeight(.semibold)
        }
        .foregroundColor(.white)
    }
}

// Extended variant with custom size
extension DropFAB {
    func fabSize(_ size: CGFloat) -> some View {
        self.frame(width: size, height: size)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 24) {
        // Icon only
        DropFAB(icon: "icon-plus", action: {})

        // Custom label
        DropFAB(action: {}) {
            Image(systemName: "sparkles")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.white)
        }
    }
    .padding()
    .background(Color.dropBackground)
}
