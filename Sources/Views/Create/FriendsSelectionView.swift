import SwiftUI

// MARK: - Friend Model

struct Friend: Identifiable {
    let id: String
    let name: String
    let avatarURL: URL?
}

// MARK: - Friend Chip

struct FriendChip: View {
    let friend: Friend
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: DropSpacing.sm) {
                ZStack(alignment: .topTrailing) {
                    AsyncImage(url: friend.avatarURL) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle()
                            .fill(Color.dropDivider)
                            .overlay(
                                Text(String(friend.name.prefix(1)))
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.dropTextSecondary)
                            )
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())

                    if isSelected {
                        Circle()
                            .fill(Color.dropAccentSolid)
                            .frame(width: 18, height: 18)
                            .overlay(
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            )
                            .offset(x: 2, y: -2)
                    }
                }

                Text(friend.name)
                    .font(.system(size: 16))
                    .foregroundColor(.black)

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected ? Color.dropAccentSolid : Color.clear,
                        lineWidth: 2
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}
