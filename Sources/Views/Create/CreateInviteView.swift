import SwiftUI
import UIKit

struct CreateInviteView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let paletteTitle: String
    let startDate: Date
    let endDate: Date
    let details: String

    @State private var searchText = ""
    @State private var selectedFriends: Set<String> = []
    @State private var isCreating = false

    let mockFriends = [
        Friend(id: "1", name: "Sarah", avatarURL: URL(string: "https://i.pravatar.cc/80?img=5")),
        Friend(id: "2", name: "Mike", avatarURL: URL(string: "https://i.pravatar.cc/80?img=12")),
        Friend(id: "3", name: "Jen", avatarURL: URL(string: "https://i.pravatar.cc/80?img=9")),
        Friend(id: "4", name: "Alex", avatarURL: URL(string: "https://i.pravatar.cc/80?img=11")),
        Friend(id: "5", name: "Chris", avatarURL: URL(string: "https://i.pravatar.cc/80?img=8")),
        Friend(id: "6", name: "Dana", avatarURL: URL(string: "https://i.pravatar.cc/80?img=16"))
    ]

    var filteredFriends: [Friend] {
        if searchText.isEmpty { return mockFriends }
        return mockFriends.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        ZStack {
            Color.dropBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Back + Skip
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

                    Button {
                        createPalette()
                    } label: {
                        Text("Skip")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(Color(hex: "AEAEAE"))
                    }
                }
                .padding(.top, DropSpacing.sm)
                .padding(.horizontal, 20)

                Spacer()
                    .frame(height: 40)

                // Title
                VStack(spacing: 12) {
                    Text("Who's in?")
                        .font(.system(size: 14, weight: .light))
                        .foregroundColor(Color(hex: "AEAEAE"))

                    if !selectedFriends.isEmpty {
                        Text("\(selectedFriends.count) friend\(selectedFriends.count == 1 ? "" : "s") selected")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.black)
                    }
                }

                Spacer()
                    .frame(height: 24)

                // Search bar
                HStack(spacing: 8) {
                    Image("icon-search")
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 16, height: 16)
                        .foregroundColor(.dropTextSecondary)

                    TextField("Search friends...", text: $searchText)
                        .font(.system(size: 16))
                        .foregroundColor(.black)
                        .tint(.dropAccentSolid)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.horizontal, 24)

                Spacer()
                    .frame(height: 20)

                // Friends list + invite via apps
                ScrollView {
                    // On the app
                    VStack(alignment: .leading, spacing: 12) {
                        Text("On Drops")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color(hex: "AEAEAE"))
                            .padding(.horizontal, 24)

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)
                            ],
                            spacing: 10
                        ) {
                            ForEach(filteredFriends) { friend in
                                FriendChip(
                                    friend: friend,
                                    isSelected: selectedFriends.contains(friend.id)
                                ) {
                                    toggleFriend(friend.id)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    Spacer()
                        .frame(height: 28)

                    // Invite from other apps
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Invite from")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color(hex: "AEAEAE"))
                            .padding(.horizontal, 24)

                        HStack(spacing: 12) {
                            InviteAppButton(
                                name: "WhatsApp",
                                color: Color(hex: "25D366"),
                                icon: "message.fill"
                            ) {
                                openShareSheet(for: "whatsapp")
                            }

                            InviteAppButton(
                                name: "Instagram",
                                color: LinearGradient(
                                    colors: [Color(hex: "833AB4"), Color(hex: "FD1D1D"), Color(hex: "F77737")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                icon: "camera.fill"
                            ) {
                                openShareSheet(for: "instagram")
                            }

                            InviteAppButton(
                                name: "Facebook",
                                color: Color(hex: "1877F2"),
                                icon: "person.2.fill"
                            ) {
                                openShareSheet(for: "facebook")
                            }

                            InviteAppButton(
                                name: "More",
                                color: Color(hex: "E1DFDF"),
                                icon: "square.and.arrow.up",
                                isDark: true
                            ) {
                                openShareSheet(for: "share")
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    Spacer()
                        .frame(height: 24)

                    // Copy link
                    Button {
                        UIPasteboard.general.string = "https://drops.app/invite/abc123"
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "link")
                                .font(.system(size: 14))
                            Text("Copy invite link")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(Color(hex: "AEAEAE"))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .clipShape(Capsule())
                    }

                    Spacer()
                        .frame(height: 120)
                }
            }

            // Create button
            VStack {
                Spacer()

                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [Color.dropBackground.opacity(0), Color.dropBackground],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 40)

                    Button {
                        createPalette()
                    } label: {
                        Group {
                            if isCreating {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(selectedFriends.isEmpty ? "Create palette" : "Create with \(selectedFriends.count) friend\(selectedFriends.count == 1 ? "" : "s")")
                            }
                        }
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 48)
                        .padding(.vertical, 16)
                        .background(LinearGradient.dropPrimary)
                        .clipShape(Capsule())
                        .shadow(color: Color(hex: "3163CF").opacity(0.4), radius: 12)
                    }
                    .disabled(isCreating)
                    .padding(.bottom, 60)
                    .frame(maxWidth: .infinity)
                    .background(Color.dropBackground)
                }
            }
        }
        .navigationBarHidden(true)
    }

    private func toggleFriend(_ id: String) {
        if selectedFriends.contains(id) {
            selectedFriends.remove(id)
        } else {
            selectedFriends.insert(id)
        }
    }

    private func createPalette() {
        guard !isCreating else { return }
        isCreating = true

        Task {
            do {
                let paletteId = try await store.createPalette(
                    title: paletteTitle,
                    startDate: startDate,
                    endDate: endDate,
                    vibes: details,
                    memberIds: Array(selectedFriends)
                )

                await MainActor.run {
                    router.goToRoot()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        router.navigate(to: .palette(id: paletteId))
                    }
                }
            } catch {
                print("[CreateInvite] Create failed: \(error)")
                // Fallback: navigate with a new UUID anyway
                await MainActor.run {
                    let fallbackId = UUID()
                    router.goToRoot()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        router.navigate(to: .palette(id: fallbackId))
                    }
                }
            }
            isCreating = false
        }
    }

    private func openShareSheet(for platform: String) {
        let inviteText = "Join my plan \"\(paletteTitle)\" on Drops! https://drops.app/invite/abc123"

        // Try deep linking to specific apps
        switch platform {
        case "whatsapp":
            if let url = URL(string: "whatsapp://send?text=\(inviteText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"),
               UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
                return
            }
        case "instagram":
            if let url = URL(string: "instagram://sharesheet"),
               UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
                return
            }
        case "facebook":
            if let url = URL(string: "fb://"),
               UIApplication.shared.canOpenURL(url) {
                // Fall through to share sheet with Facebook pre-selected
                break
            }
        default:
            break
        }

        // Fall back to native share sheet
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootVC = window.rootViewController else { return }

        let activityVC = UIActivityViewController(
            activityItems: [inviteText],
            applicationActivities: nil
        )

        // Find the topmost presented controller
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }

        topVC.present(activityVC, animated: true)
    }
}

// MARK: - Invite App Button

private struct InviteAppButton<S: ShapeStyle>: View {
    let name: String
    let color: S
    let icon: String
    var isDark: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(isDark ? .dropTextPrimary : .white)
                    .frame(width: 52, height: 52)
                    .background(color)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                Text(name)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color(hex: "AEAEAE"))
            }
        }
        .frame(maxWidth: .infinity)
    }
}
