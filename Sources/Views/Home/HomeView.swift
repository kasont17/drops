import SwiftUI

struct HomeView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store

    @State private var selectedFilter: HomeFilter = .all
    @State private var showSearch = false
    @State private var showNotifications = false
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool

    enum HomeFilter: String, CaseIterable {
        case all = "All"
        case pinned = "Pinned"
        case recent = "Recent"
        case drafts = "Drafts"
    }

    private var filteredPalettes: [Palette] {
        switch selectedFilter {
        case .all:
            return store.palettes
        case .pinned:
            return store.palettes.filter { store.pinnedPaletteIds.contains($0.id) }
        case .recent:
            return store.palettes.sorted { $0.updatedAt > $1.updatedAt }
        case .drafts:
            return store.palettes.filter { $0.status == .active && ($0.tiles?.isEmpty ?? true) }
        }
    }

    private var filteredMockPalettes: [MockPalette] {
        // For mock data, all filters show same data except pinned
        switch selectedFilter {
        case .pinned:
            return MockPalettes.all.filter { store.pinnedPaletteIds.contains($0.id) }
        default:
            return MockPalettes.all
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.dropBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: DropSpacing.lg) {
                    // Header
                    HStack {
                        Color.clear
                            .frame(width: 48, height: 48)

                        Spacer()

                        Image("DropsLogo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 48, height: 48)

                        Spacer()

                        Button {
                            router.navigate(to: .profile(userId: nil))
                        } label: {
                            AsyncImage(url: URL(string: "https://i.pravatar.cc/80?img=3")) { image in
                                image.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Circle().fill(Color.dropDivider)
                            }
                            .frame(width: 48, height: 48)
                            .clipShape(Circle())
                            .background(Color.white)
                            .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, DropSpacing.screenMargin)
                    .padding(.top, DropSpacing.md)

                    // Filter Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DropSpacing.sm) {
                            ForEach(HomeFilter.allCases, id: \.self) { filter in
                                FilterChip(
                                    label: filter.rawValue,
                                    isSelected: selectedFilter == filter
                                ) {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedFilter = filter
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, DropSpacing.screenMargin)
                    }
                    .padding(.vertical, DropSpacing.sm)

                    // Palette Cards
                    if store.isLoadingPalettes {
                        VStack(spacing: DropSpacing.lg) {
                            ForEach(0..<2, id: \.self) { _ in
                                LoadingCardView()
                            }
                        }
                        .padding(.horizontal, DropSpacing.screenMargin)
                    } else if store.palettes.isEmpty {
                        // Show mock data when no backend data
                        let palettes = filteredMockPalettes.filter { palette in
                            searchText.isEmpty || palette.title.localizedCaseInsensitiveContains(searchText)
                        }

                        if palettes.isEmpty {
                            emptyStateView
                        } else {
                            VStack(spacing: DropSpacing.lg) {
                                ForEach(palettes) { palette in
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
                    } else {
                        // Real palette data
                        let palettes = filteredPalettes.filter { palette in
                            searchText.isEmpty || palette.title.localizedCaseInsensitiveContains(searchText)
                        }

                        if palettes.isEmpty {
                            emptyStateView
                        } else {
                            VStack(spacing: DropSpacing.lg) {
                                ForEach(palettes) { palette in
                                    RealPaletteCardView(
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

                    Spacer().frame(height: 120)
                }
            }

            // Bottom bar: morphing nav ↔ search
            if showSearch {
                // Morphed search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16))
                        .foregroundColor(.dropTextSecondary)

                    TextField("Search palettes...", text: $searchText)
                        .font(.system(size: 16))
                        .foregroundColor(.dropTextPrimary)
                        .focused($isSearchFocused)

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.dropTextSecondary)
                        }
                    }

                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            showSearch = false
                            searchText = ""
                            isSearchFocused = false
                        }
                    } label: {
                        Text("Cancel")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.dropAccentSolid)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.dropDivider.opacity(0.4), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.1), radius: 8)
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.bottom, DropSpacing.sm)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.8, anchor: .leading).combined(with: .opacity),
                    removal: .scale(scale: 0.8, anchor: .leading).combined(with: .opacity)
                ))
            } else {
                BottomNavBar(
                    onHomeTap: { },
                    onSearchTap: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            showSearch = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                isSearchFocused = true
                            }
                        }
                    },
                    onNotificationsTap: {
                        withAnimation(.spring(response: 0.4)) {
                            showNotifications = true
                        }
                    },
                    onCreateTap: {
                        router.navigate(to: .create)
                    }
                )
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.bottom, DropSpacing.sm)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.8, anchor: .leading).combined(with: .opacity),
                    removal: .scale(scale: 0.8, anchor: .leading).combined(with: .opacity)
                ))
            }

            // Notifications overlay
            if showNotifications {
                NotificationsOverlay(isPresented: $showNotifications)
                    .transition(.opacity)
            }
        }
        .navigationBarHidden(true)
        .task {
            await store.loadPalettes()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: selectedFilter == .pinned ? "pin" : "tray")
                .font(.system(size: 36))
                .foregroundColor(.dropTextSecondary)

            Text(selectedFilter == .pinned ? "No pinned palettes" : "No palettes yet")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.dropTextPrimary)

            Text(selectedFilter == .pinned ? "Pin palettes to find them quickly" : "Create your first palette to get started")
                .font(.system(size: 14))
                .foregroundColor(.dropTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
        .padding(.horizontal, DropSpacing.screenMargin)
    }
}

// MARK: - Notifications Overlay (cards pop in one by one)

struct NotificationsOverlay: View {
    @Binding var isPresented: Bool
    @State private var visibleCards: [Int] = []

    private let notifications: [(avatarURL: String?, isBen: Bool, title: String, time: String)] = [
        ("https://i.pravatar.cc/80?img=5", false, "Sarah joined Tokyo trip 2027", "2h ago"),
        ("https://i.pravatar.cc/80?img=12", false, "Mike reacted to Ichiran Ramen", "5h ago"),
        (nil, true, "3 new spots added to NYC Eats", "1d ago"),
        ("https://i.pravatar.cc/80?img=9", false, "Jen pinned Shibuya Crossing", "2d ago"),
    ]

    var body: some View {
        ZStack {
            // Lightly blurred background
            Color.black.opacity(0.15)
                .ignoresSafeArea()
                .background(.thinMaterial)
                .ignoresSafeArea()
                .onTapGesture {
                    dismissAll()
                }

            VStack(spacing: 12) {
                // Close button (top right)
                HStack {
                    Spacer()
                    Button {
                        dismissAll()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.dropTextSecondary)
                            .frame(width: 36, height: 36)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                    }
                }
                .padding(.top, DropSpacing.md)

                Spacer()

                ForEach(Array(notifications.enumerated()), id: \.offset) { index, notif in
                    if visibleCards.contains(index) {
                        NotificationCard(
                            avatarURL: notif.avatarURL,
                            isBen: notif.isBen,
                            title: notif.title,
                            time: notif.time
                        )
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity).combined(with: .scale(scale: 0.8)),
                            removal: .opacity.combined(with: .scale(scale: 0.9))
                        ))
                    }
                }

                Spacer().frame(height: 100)
            }
            .padding(.horizontal, DropSpacing.screenMargin)
        }
        .onAppear {
            popInCards()
        }
    }

    private func popInCards() {
        for i in 0..<notifications.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.12) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                    visibleCards.append(i)
                }
            }
        }
    }

    private func dismissAll() {
        for i in (0..<notifications.count).reversed() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(notifications.count - 1 - i) * 0.06) {
                withAnimation(.easeOut(duration: 0.2)) {
                    visibleCards.removeAll { $0 == i }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation { isPresented = false }
        }
    }
}

private struct NotificationCard: View {
    let avatarURL: String?
    let isBen: Bool
    let title: String
    let time: String

    var body: some View {
        HStack(spacing: 14) {
            if isBen {
                BenAvatar(size: 40)
            } else if let urlString = avatarURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(Color.dropDivider)
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.dropDivider)
                    .frame(width: 40, height: 40)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.dropTextPrimary)
                Text(time)
                    .font(.system(size: 12))
                    .foregroundColor(.dropTextSecondary)
            }

            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.1), radius: 12, y: 4)
    }
}

// MARK: - Real Palette Card (from Supabase data)

struct RealPaletteCardView: View {
    let palette: Palette
    let isPinned: Bool
    let onPin: () -> Void
    var onTap: () -> Void = {}

    // Generate a consistent activity string from palette data
    private var activityText: String {
        if let activity = palette.recentActivity, !activity.isEmpty {
            return activity
        }
        // Fallback activity based on palette state
        let tileCount = palette.tiles?.count ?? 0
        if tileCount > 0 {
            return "\(tileCount) spot\(tileCount == 1 ? "" : "s") added"
        }
        return "Just created"
    }

    // Generate collage image URLs from tiles or fallback to seed-based
    private var collageImageURLs: [URL] {
        // Try real tile images first
        if let tiles = palette.tiles {
            let realURLs = tiles.compactMap(\.imageURL)
            if !realURLs.isEmpty {
                return Array(realURLs.prefix(3))
            }
            // Fallback: generate from tile titles
            let seedURLs = tiles.prefix(3).compactMap { tile in
                URL(string: "https://picsum.photos/seed/\(tile.title.replacingOccurrences(of: " ", with: ""))/300/400")
            }
            if !seedURLs.isEmpty { return seedURLs }
        }
        // Final fallback: generate from palette title
        let seed = palette.title.replacingOccurrences(of: " ", with: "")
        return (0..<3).compactMap { i in
            URL(string: "https://picsum.photos/seed/\(seed)\(i)/300/400")
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                // Meta row
                HStack {
                    HStack(spacing: 4) {
                        Image("icon-clock")
                            .renderingMode(.template)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 12, height: 12)
                        Text(timeAgo(from: palette.updatedAt))
                            .font(.dropCaption1)
                    }
                    .foregroundColor(.dropTextSecondary)

                    Spacer()

                    HStack(spacing: 4) {
                        Text("\(palette.members?.count ?? 0)")
                            .font(.dropCaption1)
                        Image("icon-profile")
                            .renderingMode(.template)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 12, height: 12)
                    }
                    .foregroundColor(.dropTextSecondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, DropSpacing.lg)

                // Title
                Text(palette.title)
                    .font(.dropTitle2)
                    .foregroundColor(.dropTextPrimary)
                    .frame(maxWidth: .infinity)

                // Activity shimmer (no date)
                Text(activityText)
                    .font(.dropCaption1)
                    .foregroundStyle(LinearGradient.dropShimmer)
                    .padding(.top, DropSpacing.sm)

                Spacer().frame(height: 20)

                // Collage images — bottom cropped by card clip
                RealCollageView(imageURLs: collageImageURLs)
                    .frame(height: 130)
                    .padding(.horizontal, 20)
                    .padding(.bottom, -12)
            }
            .background(Color.dropSurface)
            .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))
            .contentShape(RoundedRectangle(cornerRadius: DropRadius.lg))
            .onTapGesture { onTap() }
            .dropShadow(.md)

            // Pin button floats above card edge
            Button(action: onPin) {
                Image("icon-pushpin")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 20, height: 20)
                    .foregroundColor(isPinned ? .dropAccentSolid : .dropTextSecondary)
                    .frame(width: 36, height: 36)
                    .background(isPinned ? Color.dropAccentSolid.opacity(0.1) : Color.dropSurface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(isPinned ? Color.dropAccentSolid.opacity(0.3) : Color.dropDivider, lineWidth: 1))
                    .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
            }
            .offset(x: -12, y: -8)
        }
    }

    private func timeAgo(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        if interval < 3600 { return "\(Int(interval / 60))m ago" }
        if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        return "\(Int(interval / 86400))d ago"
    }
}

// MARK: - Loading Card

struct LoadingCardView: View {
    @State private var shimmer = false

    var body: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.dropDivider.opacity(shimmer ? 0.6 : 0.3))
                .frame(height: 20)
                .frame(maxWidth: 200)
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.dropDivider.opacity(shimmer ? 0.6 : 0.3))
                .frame(height: 14)
                .frame(maxWidth: 150)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
        .background(Color.dropSurface)
        .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever()) {
                shimmer = true
            }
        }
    }
}

// MARK: - Mock Palette Card (fallback when no backend)

struct MockPaletteCardView: View {
    let palette: MockPalette
    let isPinned: Bool
    let onPin: () -> Void
    var onTap: () -> Void = {}

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 4) {
                        Image("icon-clock")
                            .renderingMode(.template)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 12, height: 12)
                        Text(palette.timeAgo)
                            .font(.dropCaption1)
                    }
                    .foregroundColor(.dropTextSecondary)

                    Spacer()

                    HStack(spacing: 4) {
                        Text("\(palette.memberCount)")
                            .font(.dropCaption1)
                        Image("icon-profile")
                            .renderingMode(.template)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 12, height: 12)
                    }
                    .foregroundColor(.dropTextSecondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, DropSpacing.lg)

                Text(palette.title)
                    .font(.dropTitle2)
                    .foregroundColor(.dropTextPrimary)
                    .frame(maxWidth: .infinity)

                Text(palette.dateRange)
                    .font(.dropCallout)
                    .foregroundColor(.dropTextSecondary)
                    .padding(.top, 4)

                Text(palette.activity)
                    .font(.dropCaption1)
                    .foregroundStyle(LinearGradient.dropShimmer)
                    .padding(.top, DropSpacing.sm)

                Spacer().frame(height: 20)

                FannedCollageView(paletteTitle: palette.title, imagePrompts: palette.collagePrompts)
                    .frame(height: 130)
                    .padding(.horizontal, 20)
                    .padding(.bottom, -12)
            }
            .background(Color.dropSurface)
            .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))
            .contentShape(RoundedRectangle(cornerRadius: DropRadius.lg))
            .onTapGesture { onTap() }
            .dropShadow(.md)

            // Pin button floats above card edge
            Button(action: onPin) {
                Image("icon-pushpin")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 20, height: 20)
                    .foregroundColor(isPinned ? .dropAccentSolid : .dropTextSecondary)
                    .frame(width: 36, height: 36)
                    .background(isPinned ? Color.dropAccentSolid.opacity(0.1) : Color.dropSurface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(isPinned ? Color.dropAccentSolid.opacity(0.3) : Color.dropDivider, lineWidth: 1))
                    .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
            }
            .offset(x: -12, y: -8)
        }
    }
}

// MARK: - Bottom Nav Bar

struct BottomNavBar: View {
    var onHomeTap: () -> Void = {}
    var onSearchTap: () -> Void = {}
    var onNotificationsTap: () -> Void = {}
    let onCreateTap: () -> Void

    var body: some View {
        HStack {
            HStack(spacing: 0) {
                Button(action: onHomeTap) {
                    Image("icon-home")
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 22, height: 22)
                        .foregroundColor(.dropTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color(hex: "E1DFDF"))
                        .clipShape(Circle())
                }

                Button(action: onSearchTap) {
                    Image("icon-search")
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 22, height: 22)
                        .foregroundColor(.dropTextSecondary)
                        .frame(width: 44, height: 44)
                }

                Button(action: onNotificationsTap) {
                    ZStack(alignment: .topTrailing) {
                        Image("icon-notifications")
                            .renderingMode(.template)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 22, height: 22)
                            .foregroundColor(.dropTextSecondary)
                            .frame(width: 44, height: 44)

                        Circle()
                            .fill(Color.dropError)
                            .frame(width: 8, height: 8)
                            .offset(x: -8, y: 10)
                    }
                }
            }
            .padding(6)
            .background(Color.white)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.dropDivider.opacity(0.4), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.1), radius: 8)

            Spacer()

            DropFAB(icon: "icon-plus", action: onCreateTap)
        }
    }
}

// MARK: - Fanned Collage View (3 AI-generated images, overlapping, center prominent)

struct FannedCollageView: View {
    let paletteTitle: String
    let imagePrompts: [String]

    private let rotations: [Double] = [-6, 0, 6]
    private let yOffsets: [CGFloat] = [4, -2, 4]
    private let zIndexes: [Double] = [0, 2, 1]

    var body: some View {
        ZStack {
            ForEach(Array(imagePrompts.prefix(3).enumerated()), id: \.offset) { index, prompt in
                AIImageView(
                    prompt: "Beautiful photo of \(prompt), vibrant editorial photography",
                    cacheKey: "collage-\(paletteTitle)-\(index)"
                )
                .frame(width: 100, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white, lineWidth: 3)
                )
                .rotationEffect(.degrees(rotations[index]))
                .offset(
                    x: CGFloat(index - 1) * 75,
                    y: yOffsets[index]
                )
                .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                .zIndex(zIndexes[index])
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 130)
    }
}

// MARK: - Real Collage View (from tile image URLs, max 3)

struct RealCollageView: View {
    let imageURLs: [URL]

    private var displayURLs: [URL] { Array(imageURLs.prefix(3)) }
    private let rotations: [Double] = [-6, 0, 6]
    private let yOffsets: [CGFloat] = [4, -2, 4]
    private let zIndexes: [Double] = [0, 2, 1]

    var body: some View {
        ZStack {
            ForEach(Array(displayURLs.enumerated()), id: \.offset) { index, url in
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    case .failure:
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.dropDivider.opacity(0.2))
                    default:
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.dropDivider.opacity(0.15))
                    }
                }
                .frame(width: 100, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white, lineWidth: 3)
                )
                .rotationEffect(.degrees(rotations[index]))
                .offset(
                    x: CGFloat(index - 1) * 75,
                    y: yOffsets[index]
                )
                .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                .zIndex(zIndexes[index])
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 130)
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(isSelected ? .white : Color(hex: "AEAEAE"))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color(hex: "262637") : Color.white)
                .clipShape(Capsule())
        }
    }
}

// MARK: - Mock Data

struct MockPalette: Identifiable {
    let id: UUID
    let title: String
    let dateRange: String
    let activity: String
    let timeAgo: String
    let memberCount: Int
    let dropCount: Int
    let avatarIds: [Int]
    let collagePrompts: [String]
}

struct MockPalettes {
    static let all: [MockPalette] = [
        MockPalette(
            id: UUID(),
            title: "Tokyo trip 2027",
            dateRange: "15 Mar 2027 - 28 Mar 2027",
            activity: "Sarah added Ichiran Ramen 2h ago",
            timeAgo: "2 days ago",
            memberCount: 3,
            dropCount: 50,
            avatarIds: [1, 2, 3],
            collagePrompts: ["ramen bowl", "shibuya crossing", "temple gate"]
        ),
        MockPalette(
            id: UUID(),
            title: "NYC Eats",
            dateRange: "01 Jun 2027 - 07 Jun 2027",
            activity: "Mike added a spot 5h ago",
            timeAgo: "1 week ago",
            memberCount: 4,
            dropCount: 8,
            avatarIds: [4, 5, 6],
            collagePrompts: ["new york pizza slice", "brooklyn bridge", "bagel and lox"]
        ),
        MockPalette(
            id: UUID(),
            title: "Weekend Plans",
            dateRange: "29 Mar 2027 - 30 Mar 2027",
            activity: "Jen joined the palette 1d ago",
            timeAgo: "3 days ago",
            memberCount: 2,
            dropCount: 5,
            avatarIds: [7, 8, 9],
            collagePrompts: ["brunch table", "hiking trail", "coffee latte art"]
        ),
        MockPalette(
            id: UUID(),
            title: "Bali honeymoon",
            dateRange: "10 Jul 2027 - 20 Jul 2027",
            activity: "Alex added Ubud Rice Terraces 3h ago",
            timeAgo: "5 days ago",
            memberCount: 2,
            dropCount: 24,
            avatarIds: [10, 11],
            collagePrompts: ["bali rice terraces", "tropical villa pool", "balinese temple"]
        ),
        MockPalette(
            id: UUID(),
            title: "Birthday party ideas",
            dateRange: "18 Apr 2027",
            activity: "Chris suggested a venue 1d ago",
            timeAgo: "1 day ago",
            memberCount: 5,
            dropCount: 12,
            avatarIds: [12, 13, 14],
            collagePrompts: ["birthday cake", "party decorations", "cocktail bar"]
        ),
        MockPalette(
            id: UUID(),
            title: "Summer road trip",
            dateRange: "01 Aug 2027 - 14 Aug 2027",
            activity: "Dana pinned Big Sur 4h ago",
            timeAgo: "6 hours ago",
            memberCount: 4,
            dropCount: 31,
            avatarIds: [15, 16, 17],
            collagePrompts: ["big sur coastline", "vintage camper van", "campfire"]
        )
    ]
}
