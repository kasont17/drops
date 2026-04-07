import SwiftUI

// MARK: - Profile View

struct ProfileView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var userId: UUID? = nil

    let friends: [ProfileFriend] = [
        ProfileFriend(name: "Sarah", handle: "@sarah", avatarURL: URL(string: "https://i.pravatar.cc/80?img=5")),
        ProfileFriend(name: "Mike", handle: "@mike", avatarURL: URL(string: "https://i.pravatar.cc/80?img=12")),
        ProfileFriend(name: "Jen", handle: "@jen", avatarURL: URL(string: "https://i.pravatar.cc/80?img=9")),
        ProfileFriend(name: "Alex", handle: "@alex", avatarURL: URL(string: "https://i.pravatar.cc/80?img=11")),
        ProfileFriend(name: "Chris", handle: "@chris", avatarURL: URL(string: "https://i.pravatar.cc/80?img=8")),
        ProfileFriend(name: "Dana", handle: "@dana", avatarURL: URL(string: "https://i.pravatar.cc/80?img=16")),
        ProfileFriend(name: "Jordan", handle: "@jordan", avatarURL: URL(string: "https://i.pravatar.cc/80?img=7")),
        ProfileFriend(name: "Sam", handle: "@sam", avatarURL: URL(string: "https://i.pravatar.cc/80?img=14")),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            Color.dropBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: DropSpacing.xl) {
                    // Nav bar
                    HStack {
                        Button { dismiss() } label: {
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
                        Text("Profile")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.dropTextPrimary)
                        Spacer()
                        Button {} label: {
                            Image(systemName: "gearshape")
                                .font(.system(size: 18))
                                .foregroundColor(.dropTextSecondary)
                                .frame(width: 44, height: 44)
                        }
                    }
                    .padding(.horizontal, DropSpacing.screenMargin)

                    // Profile header
                    profileHeaderView

                    // Stats — individual cards, stacked horizontally
                    statsCardsView

                    // Friends section
                    friendsSection

                    // Recent palettes (matches home screen cards)
                    recentPalettesSection
                }
                .padding(.top, DropSpacing.sm)
                .padding(.bottom, DropSpacing.xxxl)
            }
        }
        .navigationBarHidden(true)
    }

    // MARK: - Profile Header

    private var profileHeaderView: some View {
        VStack(spacing: DropSpacing.md) {
            AsyncImage(url: URL(string: "https://i.pravatar.cc/160?img=3")) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(Color.dropDivider)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.dropTextSecondary)
                    )
            }
            .frame(width: 80, height: 80)
            .clipShape(Circle())

            Text("Kason")
                .font(.dropTitle2)
                .foregroundColor(.dropTextPrimary)

            Text("@kason")
                .font(.dropCaption1)
                .foregroundColor(.dropTextSecondary)
        }
    }

    // MARK: - Stats Cards (individual cards, horizontal)

    private var statsCardsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ProfileStatCard(number: "12", label: "Palettes", icon: "square.grid.2x2", color: Color.dropAccentSolid)
                ProfileStatCard(number: "47", label: "Drops", icon: "drop.fill", color: Color(hex: "7B61FF"))
                ProfileStatCard(number: "8", label: "Friends", icon: "person.2.fill", color: Color(hex: "FF6B9D"))
            }
            .padding(.horizontal, DropSpacing.screenMargin)
        }
    }

    // MARK: - Friends Section

    private var friendsSection: some View {
        VStack(alignment: .leading, spacing: DropSpacing.md) {
            HStack {
                Text("Friends")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.dropTextPrimary)

                Spacer()

                Text("\(friends.count)")
                    .font(.system(size: 14))
                    .foregroundColor(.dropTextSecondary)
            }
            .padding(.horizontal, DropSpacing.screenMargin)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(friends) { friend in
                        Button {
                            // Navigate to friend's profile
                            router.navigate(to: .profile(userId: UUID()))
                        } label: {
                            ProfileFriendCard(friend: friend)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, DropSpacing.screenMargin)
            }
        }
    }

    // MARK: - Recent Palettes (matches home screen cards)

    private var recentPalettesSection: some View {
        VStack(alignment: .leading, spacing: DropSpacing.md) {
            Text("Palettes created by you")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.dropTextPrimary)
                .padding(.horizontal, DropSpacing.screenMargin)

            VStack(spacing: DropSpacing.lg) {
                ForEach(MockPalettes.all.prefix(3)) { palette in
                    MockPaletteCardView(
                        palette: palette,
                        isPinned: store.pinnedPaletteIds.contains(palette.id),
                        onPin: { store.togglePin(palette.id) },
                        onTap: { router.navigate(to: .palette(id: palette.id)) }
                    )
                }
            }
            .padding(.horizontal, DropSpacing.screenMargin)
        }
    }
}

// MARK: - Profile Stat Card (individual card)

private struct ProfileStatCard: View {
    let number: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            Text(number)
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(.dropTextPrimary)

            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.dropTextSecondary)
        }
        .frame(width: 120, alignment: .leading)
        .padding(16)
        .background(Color.dropSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

// MARK: - Profile Friend Card (clickable)

private struct ProfileFriendCard: View {
    let friend: ProfileFriend

    var body: some View {
        VStack(spacing: 10) {
            AsyncImage(url: friend.avatarURL) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(Color.dropDivider)
                    .overlay(
                        Text(String(friend.name.prefix(1)))
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.dropTextSecondary)
                    )
            }
            .frame(width: 56, height: 56)
            .clipShape(Circle())

            Text(friend.name)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.dropTextPrimary)
                .lineLimit(1)

            Text(friend.handle)
                .font(.system(size: 11))
                .foregroundColor(.dropTextSecondary)
                .lineLimit(1)
        }
        .frame(width: 80)
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(Color.dropSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

// MARK: - Models

struct ProfileFriend: Identifiable {
    let id = UUID()
    let name: String
    let handle: String
    let avatarURL: URL?
}

// MARK: - Preview

#Preview {
    ProfileView()
        .environment(AppRouter())
        .environment(PaletteStore())
}
