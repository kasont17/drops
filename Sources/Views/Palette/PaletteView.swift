import SwiftUI
import PhotosUI

// MARK: - Palette View

struct PaletteView: View {
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedMode: PaletteMode = .bento
    @State private var showAIChat = false
    @State private var editableTitle: String = ""
    @State private var isEditingTitle = false
    @State private var bentoNotes: [BentoNote] = []
    @State private var mediaAttachments: [MediaAttachment] = []
    @State private var showCreateNote = false
    @State private var showPhotoPicker = false
    @State private var showAudioRecorder = false
    @State private var showLocationPicker = false
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var isDrawingMode = false

    let paletteId: UUID

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.dropBackground
                .ignoresSafeArea()

            if store.isLoadingPalette {
                ZStack {
                    AIThinkingFrameView()
                        .ignoresSafeArea()

                    VStack(spacing: 8) {
                        Text("Ben is getting things ready...")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(hex: "AEAEAE"))

                        Text("Suggestions will appear shortly")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(.dropTextPrimary)
                    }
                    .multilineTextAlignment(.center)
                }
            } else {
                let _ = store.currentPalette
                let tiles = store.currentTiles

                if selectedMode == .canvas {
                    ZStack(alignment: .top) {
                        CanvasView(tiles: tiles, isDrawingMode: $isDrawingMode, bentoNotes: $bentoNotes)
                            .ignoresSafeArea()

                        if !isDrawingMode {
                            VStack(spacing: 0) {
                                PaletteHeader(
                                    title: $editableTitle,
                                    isEditingTitle: $isEditingTitle,
                                    palette: store.currentPalette,
                                    onClose: { dismiss() }
                                )
                                .background(.ultraThinMaterial)
                            }
                            .transition(.opacity)
                        }
                    }
                } else {
                    ZStack {
                        // Show gradient frame when tiles are empty
                        if tiles.isEmpty {
                            AIThinkingFrameView()
                                .ignoresSafeArea()
                        }

                        ScrollView {
                            VStack(spacing: 0) {
                                PaletteHeader(
                                    title: $editableTitle,
                                    isEditingTitle: $isEditingTitle,
                                    palette: store.currentPalette,
                                    onClose: { dismiss() }
                                )

                                // Content
                                if tiles.isEmpty {
                                    VStack(spacing: 8) {
                                        Text("Ben is getting things ready...")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(Color(hex: "AEAEAE"))

                                        Text("Suggestions will appear shortly")
                                            .font(.system(size: 18, weight: .medium))
                                            .foregroundColor(.dropTextPrimary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 60)
                                } else {
                                BentoGrid(tiles: tiles, notes: $bentoNotes, media: $mediaAttachments)
                                    .padding(.horizontal, DropSpacing.screenMargin)
                                    .padding(.top, DropSpacing.md)
                            }
                        }
                            .padding(.bottom, 120)
                        }
                    }
                }
            }

            // Bottom bar: mode toggle (left) + add menu (right)
            // Ben FAB floats above the + button
            // Hidden in draw mode
            if !isDrawingMode {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    // Ben FAB
                    Button {
                        showAIChat = true
                    } label: {
                        BenAvatar(size: 48)
                            .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                    }
                    .padding(.trailing, DropSpacing.screenMargin)
                    .padding(.bottom, 12)
                }

                HStack(alignment: .center, spacing: 12) {
                    PaletteModeToggle(selection: $selectedMode)

                    Spacer()

                    Menu {
                        Section("Add") {
                            Button {
                                showCreateNote = true
                            } label: {
                                Label("Post-it Note", systemImage: "note.text")
                            }
                            Button {
                                showPhotoPicker = true
                            } label: {
                                Label("Photos & Videos", systemImage: "photo.on.rectangle")
                            }
                            Button {
                                showAudioRecorder = true
                            } label: {
                                Label("Audio", systemImage: "waveform")
                            }
                            Button {
                                showLocationPicker = true
                            } label: {
                                Label("Location", systemImage: "mappin.and.ellipse")
                            }
                            if selectedMode == .canvas {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        isDrawingMode = true
                                    }
                                } label: {
                                    Label("Draw", systemImage: "pencil.tip")
                                }
                            }
                        }
                        Section("Plan") {
                            Button {
                                router.navigate(to: .timeline(paletteId: paletteId))
                            } label: {
                                Label("Build Itinerary", systemImage: "calendar.badge.clock")
                            }
                            Button {
                                let roundId = UUID()
                                store.currentVoteRoundId = roundId
                                router.navigate(to: .voteRound(roundId: roundId))
                            } label: {
                                Label("Start a Vote", systemImage: "hand.thumbsup")
                            }
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.dropTextPrimary)
                            .frame(width: 48, height: 48)
                            .background(.regularMaterial)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(0.7), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.1), radius: 8, y: 2)
                    }
                }
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.bottom, DropSpacing.sm)
            }
            } // end if !isDrawingMode
        }
        .animation(.easeInOut(duration: 0.2), value: isDrawingMode)
        .navigationBarHidden(true)
        .sheet(isPresented: $showAIChat) {
            AIChatView(paletteId: paletteId)
        }
        .sheet(isPresented: $showCreateNote) {
            CreateNoteSheet(notes: $bentoNotes)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showLocationPicker) {
            LocationPickerSheet(attachments: $mediaAttachments)
        }
        .sheet(isPresented: $showAudioRecorder) {
            AudioRecorderSheet(attachments: $mediaAttachments)
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotos, maxSelectionCount: 10, matching: .any(of: [.images, .videos]))
        .onChange(of: selectedPhotos) { _, newItems in
            Task {
                for item in newItems {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        let attachment = MediaAttachment(
                            type: .photo,
                            title: "Photo",
                            imageData: data
                        )
                        mediaAttachments.append(attachment)
                    }
                }
                selectedPhotos = []
            }
        }
        .task {
            await store.loadPalette(id: paletteId)
            editableTitle = store.currentPalette?.title ?? "Untitled"
        }
    }
}

// MARK: - Palette Mode

enum PaletteMode {
    case canvas, bento
}

// MARK: - Palette Header (title + close on same line)

struct PaletteHeader: View {
    @Binding var title: String
    @Binding var isEditingTitle: Bool
    let palette: Palette?
    let onClose: () -> Void

    var body: some View {
        ZStack {
            // Centered title — tap to edit details
            Text(title)
                .font(.dropCallout)
                .foregroundColor(.dropTextSecondary)
                .lineLimit(1)
                .onTapGesture {
                    isEditingTitle = true
                }

            // Close button pinned to trailing edge
            HStack {
                Spacer()
                Button(action: onClose) {
                    Image("icon-xmark")
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 12, height: 12)
                        .foregroundColor(.dropTextSecondary)
                        .frame(width: 32, height: 32)
                        .background(Color.dropDivider.opacity(0.5))
                        .clipShape(Circle())
                }
            }
        }
        .padding(.horizontal, DropSpacing.screenMargin)
        .padding(.top, DropSpacing.sm)
        .padding(.bottom, DropSpacing.sm)
        .sheet(isPresented: $isEditingTitle) {
            PaletteSettingsSheet(title: $title, palette: palette)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
}

// MARK: - Palette Settings Sheet

struct PaletteSettingsSheet: View {
    @Binding var title: String
    let palette: Palette?
    @Environment(\.dismiss) private var dismiss
    @State private var editingTitle: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date()

    private var dateFormatter: DateFormatter {
        let df = DateFormatter()
        df.dateFormat = "dd MMM yyyy"
        return df
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Name") {
                    TextField("Palette name", text: $editingTitle)
                        .font(.dropBody)
                }

                Section("Dates") {
                    DatePicker("Start", selection: $startDate, displayedComponents: .date)
                        .font(.dropBody)
                    DatePicker("End", selection: $endDate, displayedComponents: .date)
                        .font(.dropBody)
                }

                if let vibes = palette?.vibes, !vibes.isEmpty {
                    Section("Vibes") {
                        Text(vibes)
                            .font(.dropBody)
                            .foregroundColor(.dropTextPrimary)
                    }
                }

                if let members = palette?.members, !members.isEmpty {
                    Section("Members") {
                        Text("\(members.count) member\(members.count == 1 ? "" : "s")")
                            .font(.dropBody)
                            .foregroundColor(.dropTextSecondary)
                    }
                }
            }
            .navigationTitle("Palette Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        if !editingTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                            title = editingTitle
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            editingTitle = title
            startDate = palette?.startDate ?? Date()
            endDate = palette?.endDate ?? Date()
        }
    }
}

// MARK: - Avatar Stack

struct AvatarStack: View {
    let members: [PaletteMember]
    let maxVisible: Int

    var body: some View {
        HStack(spacing: -8) {
            ForEach(members.prefix(maxVisible)) { member in
                Circle()
                    .fill(gradientForUser(member.userId))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Circle()
                            .stroke(Color.dropSurface, lineWidth: 2)
                    )
            }
        }
    }

    private func gradientForUser(_ userId: UUID) -> LinearGradient {
        let gradients = [
            LinearGradient(colors: [Color(hex: "FF6B9D"), Color(hex: "C06C84")], startPoint: .topLeading, endPoint: .bottomTrailing),
            LinearGradient(colors: [Color(hex: "4facfe"), Color(hex: "00f2fe")], startPoint: .topLeading, endPoint: .bottomTrailing),
            LinearGradient(colors: [Color(hex: "43e97b"), Color(hex: "38f9d7")], startPoint: .topLeading, endPoint: .bottomTrailing),
        ]
        return gradients[abs(userId.hashValue) % gradients.count]
    }
}

// MARK: - Palette Mode Toggle (pill style, like home bottom nav)

struct PaletteModeToggle: View {
    @Binding var selection: PaletteMode

    var body: some View {
        HStack(spacing: 4) {
            Button {
                withAnimation(.spring(response: 0.3)) { selection = .bento }
            } label: {
                Image("icon-grid")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundColor(selection == .bento ? .dropTextPrimary : .dropTextSecondary)
                    .frame(width: 44, height: 44)
                    .background(selection == .bento ? Color(hex: "E1DFDF") : Color.clear)
                    .clipShape(Circle())
            }

            Button {
                withAnimation(.spring(response: 0.3)) { selection = .canvas }
            } label: {
                Image("icon-hand-draw")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundColor(selection == .canvas ? .dropTextPrimary : .dropTextSecondary)
                    .frame(width: 44, height: 44)
                    .background(selection == .canvas ? Color(hex: "E1DFDF") : Color.clear)
                    .clipShape(Circle())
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
    }
}

// MARK: - Bento Note Model

struct BentoNote: Identifiable {
    let id = UUID()
    var text: String
    var color: Color
    var drawings: [DrawingLine] = []
    var createdAt = Date()

    static let noteColors: [Color] = [
        Color(hex: "FFE8A3"),  // yellow
        Color(hex: "FFB5B5"),  // pink
        Color(hex: "B5F0C8"),  // green
        Color(hex: "B5E8F0"),  // mint
        Color(hex: "B5C8F0"),  // blue
        Color(hex: "E8B5F0"),  // purple
    ]
}

// MARK: - Bento Grid (tiles + notes + media, tap for detail sheet)

struct BentoGrid: View {
    let tiles: [Tile]
    @Binding var notes: [BentoNote]
    @Binding var media: [MediaAttachment]
    @State private var selectedTile: Tile?

    let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            // Media attachments first
            ForEach(media) { item in
                MediaAttachmentCard(attachment: item)
            }

            // Notes
            ForEach(notes) { note in
                BentoNoteCard(note: note)
            }

            // Then tiles
            ForEach(tiles) { tile in
                SimpleBentoTile(tile: tile)
                    .onTapGesture {
                        selectedTile = tile
                    }
            }
        }
        .sheet(item: $selectedTile) { tile in
            TileDetailSheet(tile: tile)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
}

// MARK: - Bento Note Card (post-it style)

struct BentoNoteCard: View {
    let note: BentoNote

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Drawing layer
            if !note.drawings.isEmpty {
                DrawingStrokesView(lines: note.drawings, currentLine: nil)
            }

            // Text layer
            if !note.text.isEmpty {
                Text(note.text)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(hex: "1A1A2E"))
                    .lineLimit(6)
                    .padding(14)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .aspectRatio(1, contentMode: .fit)
        .background(note.color)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }
}

// MARK: - Create Note Sheet

struct CreateNoteSheet: View {
    @Binding var notes: [BentoNote]
    @Environment(\.dismiss) private var dismiss
    @State private var noteText = ""
    @State private var selectedColor: Color = BentoNote.noteColors[0]
    @State private var isDrawingOnNote = false
    @State private var noteDrawings: [DrawingLine] = []
    @State private var currentNoteLine: DrawingLine?
    @State private var noteDrawColor: Color = .black
    @State private var noteDrawWidth: CGFloat = 3
    @FocusState private var isNoteFocused: Bool

    private let drawColors: [Color] = [
        .black, Color(hex: "3163CF"), Color(hex: "FF3B5C"),
        Color(hex: "43e97b"), Color(hex: "FFB347"), .white
    ]
    private let drawWidths: [CGFloat] = [2, 4, 8]

    var body: some View {
        VStack(spacing: 16) {
            // Note preview (square)
            GeometryReader { geo in
                let size = min(geo.size.width, geo.size.width)
                ZStack(alignment: .topLeading) {
                    // Drawing layer
                    DrawingStrokesView(lines: noteDrawings, currentLine: currentNoteLine)

                    // Text (only when not drawing)
                    if !isDrawingOnNote {
                        TextField("Write your note...", text: $noteText, axis: .vertical)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(Color(hex: "1A1A2E"))
                            .lineLimit(3...8)
                            .padding(16)
                            .focused($isNoteFocused)
                    }

                    // Drawing gesture overlay
                    if isDrawingOnNote {
                        Color.clear
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let point = value.location
                                        if currentNoteLine == nil {
                                            currentNoteLine = DrawingLine(points: [point], color: noteDrawColor, width: noteDrawWidth)
                                        } else {
                                            currentNoteLine?.points.append(point)
                                        }
                                    }
                                    .onEnded { _ in
                                        if let line = currentNoteLine {
                                            noteDrawings.append(line)
                                        }
                                        currentNoteLine = nil
                                    }
                            )
                    }
                }
                .frame(width: size, height: size)
                .background(selectedColor)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .aspectRatio(1, contentMode: .fit)
            .padding(.horizontal, 20)
            .padding(.top, 16)

            // Mode toggle + color picker
            VStack(spacing: 12) {
                // Text / Draw toggle
                HStack(spacing: 12) {
                    Button {
                        isDrawingOnNote = false
                        isNoteFocused = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "character.cursor.ibeam")
                                .font(.system(size: 13))
                            Text("Type")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(isDrawingOnNote ? .dropTextSecondary : .white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(isDrawingOnNote ? Color.dropDivider.opacity(0.5) : Color(hex: "1A1A2E"))
                        .clipShape(Capsule())
                    }

                    Button {
                        isNoteFocused = false
                        isDrawingOnNote = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "pencil.tip")
                                .font(.system(size: 13))
                            Text("Draw")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(isDrawingOnNote ? .white : .dropTextSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(isDrawingOnNote ? Color(hex: "1A1A2E") : Color.dropDivider.opacity(0.5))
                        .clipShape(Capsule())
                    }

                    Spacer()

                    if isDrawingOnNote && !noteDrawings.isEmpty {
                        Button {
                            noteDrawings.removeLast()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 14))
                                .foregroundColor(.dropTextSecondary)
                        }
                    }
                }

                if isDrawingOnNote {
                    // Drawing color + width
                    HStack(spacing: 8) {
                        ForEach(drawColors.indices, id: \.self) { i in
                            Circle()
                                .fill(drawColors[i])
                                .frame(width: 24, height: 24)
                                .overlay(Circle().stroke(drawColors[i] == .white ? Color(hex: "D0D0D0") : Color.clear, lineWidth: 1))
                                .overlay(Circle().stroke(Color.white, lineWidth: noteDrawColor == drawColors[i] ? 2.5 : 0))
                                .scaleEffect(noteDrawColor == drawColors[i] ? 1.1 : 1.0)
                                .onTapGesture { noteDrawColor = drawColors[i] }
                        }

                        Spacer()

                        ForEach(drawWidths, id: \.self) { w in
                            Circle()
                                .fill(noteDrawWidth == w ? noteDrawColor : Color(hex: "AEAEAE"))
                                .frame(width: w + 6, height: w + 6)
                                .onTapGesture { noteDrawWidth = w }
                        }
                    }
                } else {
                    // Note color picker
                    HStack(spacing: 10) {
                        ForEach(BentoNote.noteColors, id: \.self) { color in
                            Circle()
                                .fill(color)
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .stroke(selectedColor == color ? Color(hex: "1A1A2E") : Color.clear, lineWidth: 2.5)
                                        .padding(2)
                                )
                                .onTapGesture { selectedColor = color }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)

            Spacer()

            // Save button
            Button {
                let hasContent = !noteText.isEmpty || !noteDrawings.isEmpty
                if hasContent {
                    let note = BentoNote(text: noteText, color: selectedColor, drawings: noteDrawings)
                    notes.append(note)
                    dismiss()
                }
            } label: {
                Text("Save")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background {
                        let hasContent = !noteText.isEmpty || !noteDrawings.isEmpty
                        if hasContent {
                            LinearGradient.dropPrimary
                        } else {
                            Color.dropDivider
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(noteText.isEmpty && noteDrawings.isEmpty)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .onAppear { isNoteFocused = true }
    }
}

// MARK: - Simple Bento Tile (title + circular image at bottom-right)

struct SimpleBentoTile: View {
    let tile: Tile

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // Card content
            VStack(alignment: .leading, spacing: 0) {
                Text(tile.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.dropTextPrimary)
                    .lineLimit(3)
                    .padding(.top, 16)
                    .padding(.horizontal, 14)

                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 160)
            .background(categoryColor.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.dropDivider.opacity(0.3), lineWidth: 0.5)
            )

            // Circular AI-generated image at bottom-right
            AIImageView(
                prompt: "\(tile.title), simple clean photo",
                cacheKey: "tile-\(tile.id.uuidString)"
            )
            .frame(width: 64, height: 64)
            .clipShape(Circle())
            .overlay(
                Circle()
                    .stroke(Color.white, lineWidth: 3)
            )
            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
            .offset(x: -10, y: -10)
        }
    }

    private var categoryColor: Color {
        switch tile.category {
        case "food": return Color(hex: "FF6B9D")
        case "activity": return Color(hex: "4facfe")
        case "sight": return Color(hex: "FFB347")
        case "nightlife": return Color(hex: "7B61FF")
        case "shopping": return Color(hex: "43e97b")
        default: return Color.dropDivider
        }
    }
}

// MARK: - Tile Detail Sheet

struct TileDetailSheet: View {
    let tile: Tile
    var photos: [Data] = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // AI Image
                AIImageView(
                    prompt: "Beautiful photograph of \(tile.title), editorial travel photography, vibrant",
                    cacheKey: "detail-\(tile.id.uuidString)"
                )
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // Title
                Text(tile.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.dropTextPrimary)

                // Category + source
                HStack(spacing: 8) {
                    if let category = tile.category {
                        Text(category)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.dropTextSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.dropBackground)
                            .clipShape(Capsule())
                    }

                    Text(tile.source == .ai ? "Suggested" : "Added by you")
                        .font(.system(size: 13))
                        .foregroundColor(.dropTextSecondary)
                }

                // Description
                if let desc = tile.description {
                    Text(desc)
                        .font(.system(size: 15))
                        .foregroundColor(.dropTextSecondary)
                        .lineSpacing(4)
                }

                // Location
                if let location = tile.location {
                    HStack(spacing: 6) {
                        Image("icon-pushpin")
                            .renderingMode(.template)
                            .resizable()
                            .frame(width: 14, height: 14)
                            .foregroundColor(.dropAccentSolid)
                        Text(location.address ?? "Pinned location")
                            .font(.system(size: 14))
                            .foregroundColor(.dropTextPrimary)
                    }
                }

                // User photos
                if !photos.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Photos")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.dropTextPrimary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(photos.enumerated()), id: \.offset) { _, data in
                                    if let uiImage = UIImage(data: data) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 120, height: 120)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                }
                            }
                        }
                    }
                }

                Spacer(minLength: 40)
            }
            .padding(20)
        }
    }
}

// MARK: - Drawing Line Model

struct DrawingLine: Identifiable {
    let id = UUID()
    var points: [CGPoint]
    let color: Color
    let width: CGFloat
}

// MARK: - Canvas View (FigJam-inspired)

struct CanvasView: View {
    let tiles: [Tile]
    @Binding var isDrawingMode: Bool
    @Binding var bentoNotes: [BentoNote]

    @State private var canvasOffset: CGSize = .zero
    @State private var lastCanvasOffset: CGSize = .zero
    @State private var canvasScale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var tilePositions: [UUID: CGPoint] = [:]
    @State private var dragStartPositions: [UUID: CGPoint] = [:]
    @State private var hasInitialized = false
    @State private var draggingTileId: UUID?
    @State private var showAddNote = false
    @State private var newNoteText = ""

    // Drawing state
    @State private var drawingLines: [DrawingLine] = []
    @State private var currentLine: DrawingLine?
    @State private var drawingColor: Color = .black
    @State private var drawingWidth: CGFloat = 3
    @State private var showDrawingToolbar = false

    private let canvasSize: CGFloat = 2000

    private let markerColors: [Color] = [
        .black,
        Color(hex: "3163CF"),  // blue
        Color(hex: "FF3B5C"),  // red
        Color(hex: "43e97b"),  // green
        Color(hex: "FFB347"),  // orange
        Color(hex: "9B59B6"),  // purple
        .white
    ]

    private let markerWidths: [CGFloat] = [2, 4, 8, 14]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Grid background
                DotGridBackground()
                    .frame(width: canvasSize, height: canvasSize)

                // Tiles (only interactive when not drawing)
                ForEach(tiles) { tile in
                    CanvasTileView(tile: tile, isDragging: draggingTileId == tile.id)
                        .position(tilePositions[tile.id] ?? defaultPosition(for: tile))
                        .gesture(
                            isDrawingMode ? nil :
                            DragGesture()
                                .onChanged { value in
                                    if draggingTileId == nil {
                                        draggingTileId = tile.id
                                        dragStartPositions[tile.id] = tilePositions[tile.id] ?? defaultPosition(for: tile)
                                    }
                                    let base = dragStartPositions[tile.id]!
                                    tilePositions[tile.id] = CGPoint(
                                        x: base.x + value.translation.width / canvasScale,
                                        y: base.y + value.translation.height / canvasScale
                                    )
                                }
                                .onEnded { _ in
                                    draggingTileId = nil
                                    dragStartPositions[tile.id] = nil
                                }
                        )
                        .zIndex(draggingTileId == tile.id ? 100 : 0)
                        .allowsHitTesting(!isDrawingMode)
                }

                // Sticky notes (from bentoNotes)
                ForEach(bentoNotes) { note in
                    CanvasStickyView(note: note)
                        .position(notePosition(for: note))
                        .gesture(
                            isDrawingMode ? nil :
                            DragGesture()
                                .onChanged { value in
                                    if dragStartPositions[note.id] == nil {
                                        dragStartPositions[note.id] = notePosition(for: note)
                                    }
                                    let base = dragStartPositions[note.id]!
                                    tilePositions[note.id] = CGPoint(
                                        x: base.x + value.translation.width / canvasScale,
                                        y: base.y + value.translation.height / canvasScale
                                    )
                                }
                                .onEnded { _ in
                                    dragStartPositions[note.id] = nil
                                }
                        )
                        .allowsHitTesting(!isDrawingMode)
                }

                // Drawing strokes (above tiles and notes)
                DrawingStrokesView(lines: drawingLines, currentLine: currentLine)
                    .frame(width: canvasSize, height: canvasSize)
                    .allowsHitTesting(false)

                // Drawing input overlay (only active in drawing mode)
                if isDrawingMode {
                    Color.clear
                        .frame(width: canvasSize, height: canvasSize)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let point = value.location
                                    if currentLine == nil {
                                        currentLine = DrawingLine(points: [point], color: drawingColor, width: drawingWidth)
                                    } else {
                                        currentLine?.points.append(point)
                                    }
                                }
                                .onEnded { _ in
                                    if let line = currentLine {
                                        drawingLines.append(line)
                                    }
                                    currentLine = nil
                                }
                        )
                }
            }
            .frame(width: canvasSize, height: canvasSize)
            .scaleEffect(canvasScale)
            .offset(canvasOffset)
            .gesture(
                (!isDrawingMode && draggingTileId == nil) ?
                DragGesture()
                    .onChanged { value in
                        canvasOffset = CGSize(
                            width: lastCanvasOffset.width + value.translation.width,
                            height: lastCanvasOffset.height + value.translation.height
                        )
                    }
                    .onEnded { _ in
                        lastCanvasOffset = canvasOffset
                    }
                : nil
            )
            .gesture(
                !isDrawingMode ?
                MagnificationGesture()
                    .onChanged { value in
                        canvasScale = max(0.3, min(3.0, lastScale * value))
                    }
                    .onEnded { _ in
                        lastScale = canvasScale
                    }
                : nil
            )
            .clipped()
            .onAppear {
                if !hasInitialized {
                    let offsetX = -(canvasSize / 2 - geo.size.width / 2)
                    let offsetY = -(canvasSize / 2 - geo.size.height / 2)
                    canvasOffset = CGSize(width: offsetX, height: offsetY)
                    lastCanvasOffset = canvasOffset
                    initializePositions()
                    hasInitialized = true
                }
            }

            // Drawing toolbar overlay
            if isDrawingMode {
                VStack {
                    Spacer()

                    DrawingToolbar(
                        selectedColor: $drawingColor,
                        selectedWidth: $drawingWidth,
                        colors: markerColors,
                        widths: markerWidths,
                        onUndo: {
                            if !drawingLines.isEmpty {
                                drawingLines.removeLast()
                            }
                        },
                        onClearAll: {
                            drawingLines.removeAll()
                        },
                        onDone: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isDrawingMode = false
                            }
                        }
                    )
                    .padding(.bottom, 80)
                }
                .padding(.horizontal, DropSpacing.screenMargin)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // (Draw mode accessed via + menu)
        }
        .alert("Add a note", isPresented: $showAddNote) {
            TextField("Write something...", text: $newNoteText)
            Button("Add") {
                if !newNoteText.isEmpty {
                    let note = BentoNote(
                        text: newNoteText,
                        color: BentoNote.noteColors.randomElement()!
                    )
                    bentoNotes.append(note)
                    newNoteText = ""
                }
            }
            Button("Cancel", role: .cancel) {
                newNoteText = ""
            }
        }
    }

    private func initializePositions() {
        for (index, tile) in tiles.enumerated() {
            if tile.position != nil {
                tilePositions[tile.id] = CGPoint(x: CGFloat(tile.position!.x), y: CGFloat(tile.position!.y))
            } else {
                let col = index % 3
                let row = index / 3
                let x = canvasSize / 2 - 200 + CGFloat(col) * 220 + CGFloat.random(in: -20...20)
                let y = canvasSize / 2 - 100 + CGFloat(row) * 180 + CGFloat.random(in: -20...20)
                tilePositions[tile.id] = CGPoint(x: x, y: y)
            }
        }
    }

    private func defaultPosition(for tile: Tile) -> CGPoint {
        CGPoint(x: canvasSize / 2, y: canvasSize / 2)
    }

    private func notePosition(for note: BentoNote) -> CGPoint {
        tilePositions[note.id] ?? CGPoint(
            x: canvasSize / 2 + CGFloat.random(in: -80...80),
            y: canvasSize / 2 + CGFloat.random(in: -80...80)
        )
    }
}

// MARK: - Canvas Sticky View (renders BentoNote on canvas)

private struct CanvasStickyView: View {
    let note: BentoNote

    var body: some View {
        ZStack(alignment: .topLeading) {
            if !note.drawings.isEmpty {
                DrawingStrokesView(lines: note.drawings, currentLine: nil)
            }
            if !note.text.isEmpty {
                Text(note.text)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(hex: "1A1A2E"))
                    .lineLimit(6)
                    .padding(14)
            }
        }
        .frame(width: 150, height: 150)
        .background(note.color)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        .rotationEffect(.degrees(Double.random(in: -2...2)))
    }
}

// MARK: - Dot Grid Background

private struct DotGridBackground: View {
    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 40
            let cols = Int(geo.size.width / spacing) + 1
            let rows = Int(geo.size.height / spacing) + 1

            ZStack {
                Color.dropBackground

                ForEach(0..<rows, id: \.self) { row in
                    ForEach(0..<cols, id: \.self) { col in
                        Circle()
                            .fill(Color(hex: "AEAEAE").opacity(0.4))
                            .frame(width: 4, height: 4)
                            .position(
                                x: CGFloat(col) * spacing,
                                y: CGFloat(row) * spacing
                            )
                    }
                }
            }
        }
    }
}

// MARK: - Drawing Strokes View

private struct DrawingStrokesView: View {
    let lines: [DrawingLine]
    let currentLine: DrawingLine?

    var body: some View {
        SwiftUI.Canvas { context, _ in
            for line in lines {
                drawLine(line, in: &context)
            }
            if let current = currentLine {
                drawLine(current, in: &context)
            }
        }
    }

    private func drawLine(_ line: DrawingLine, in context: inout GraphicsContext) {
        guard line.points.count > 1 else { return }

        var path = Path()
        path.move(to: line.points[0])

        if line.points.count == 2 {
            path.addLine(to: line.points[1])
        } else {
            for i in 1..<line.points.count {
                let mid = CGPoint(
                    x: (line.points[i - 1].x + line.points[i].x) / 2,
                    y: (line.points[i - 1].y + line.points[i].y) / 2
                )
                path.addQuadCurve(to: mid, control: line.points[i - 1])
            }
            if let last = line.points.last {
                path.addLine(to: last)
            }
        }

        context.stroke(
            path,
            with: .color(line.color),
            style: StrokeStyle(lineWidth: line.width, lineCap: .round, lineJoin: .round)
        )
    }
}

// MARK: - Drawing Toolbar

private struct DrawingToolbar: View {
    @Binding var selectedColor: Color
    @Binding var selectedWidth: CGFloat
    let colors: [Color]
    let widths: [CGFloat]
    let onUndo: () -> Void
    let onClearAll: () -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Color row
            HStack(spacing: 10) {
                ForEach(colors.indices, id: \.self) { i in
                    let color = colors[i]
                    Button {
                        selectedColor = color
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 28, height: 28)
                            .overlay(
                                Circle()
                                    .stroke(color == .white ? Color(hex: "D0D0D0") : Color.clear, lineWidth: 1)
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: selectedColor == color ? 3 : 0)
                                    .shadow(color: .black.opacity(0.2), radius: 2)
                            )
                            .scaleEffect(selectedColor == color ? 1.15 : 1.0)
                    }
                }
            }

            // Width row
            HStack(spacing: 14) {
                ForEach(widths, id: \.self) { w in
                    Button {
                        selectedWidth = w
                    } label: {
                        Circle()
                            .fill(selectedWidth == w ? selectedColor : Color(hex: "AEAEAE"))
                            .frame(width: w + 8, height: w + 8)
                    }
                }

                Spacer()

                // Undo
                Button(action: onUndo) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.dropTextPrimary)
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                }

                // Clear all
                Button(action: onClearAll) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.dropError)
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                }

                // Done
                Button(action: onDone) {
                    Text("Done")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color(hex: "3163CF"))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
    }
}

// MARK: - Canvas Tile (FigJam-style sticky note)

struct CanvasTileView: View {
    let tile: Tile
    var isDragging: Bool = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(alignment: .leading, spacing: 8) {
                Text(tile.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.dropTextPrimary)
                    .lineLimit(3)
                    .padding(.top, 14)
                    .padding(.horizontal, 12)

                Spacer(minLength: 0)
            }
            .frame(width: 170, height: 170)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.dropDivider.opacity(0.3), lineWidth: 0.5)
            )

            // Circular AI-generated image
            AIImageView(
                prompt: "A single \(tile.title) object on a clean white background, product photography style, centered, white outline stroke around the object, sticker aesthetic",
                cacheKey: "tile-\(tile.id.uuidString)"
            )
            .frame(width: 56, height: 56)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white, lineWidth: 3))
            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
            .offset(x: -10, y: -10)
        }
        .shadow(color: .black.opacity(isDragging ? 0.2 : 0.08), radius: isDragging ? 16 : 6, y: isDragging ? 8 : 3)
        .scaleEffect(isDragging ? 1.05 : 1.0)
        .animation(.spring(response: 0.2), value: isDragging)
    }
}

// MARK: - Mock Data (fallback)

struct MockPaletteData {
    static let samplePalette = Palette(
        id: UUID(),
        title: "Tokyo trip 2027",
        createdBy: UUID(),
        startDate: nil,
        endDate: nil,
        vibes: nil,
        status: .active,
        createdAt: Date(),
        updatedAt: Date(),
        members: [
            PaletteMember(paletteId: UUID(), userId: UUID(), role: .owner, joinedAt: Date()),
            PaletteMember(paletteId: UUID(), userId: UUID(), role: .member, joinedAt: Date()),
            PaletteMember(paletteId: UUID(), userId: UUID(), role: .member, joinedAt: Date())
        ]
    )

    static let sampleTiles: [Tile] = [
        Tile(
            id: UUID(),
            paletteId: UUID(),
            addedBy: UUID(),
            source: .user,
            title: "Ichiran Ramen",
            description: "Best tonkotsu ramen",
            imageURL: URL(string: "https://picsum.photos/seed/ramen/400/300"),
            status: .active,
            sortOrder: 0,
            createdAt: Date(),
            addedByUser: DropUser(id: UUID(), username: "sarah", displayName: "Sarah", avatarURL: nil, createdAt: Date())
        ),
        Tile(
            id: UUID(),
            paletteId: UUID(),
            addedBy: UUID(),
            source: .ai,
            title: "Shibuya Crossing",
            description: "Iconic intersection",
            imageURL: URL(string: "https://picsum.photos/seed/shibuya/400/300"),
            status: .active,
            sortOrder: 1,
            createdAt: Date()
        ),
        Tile(
            id: UUID(),
            paletteId: UUID(),
            addedBy: UUID(),
            source: .user,
            title: "Senso-ji Temple",
            description: "Ancient Buddhist temple",
            imageURL: URL(string: "https://picsum.photos/seed/temple/400/300"),
            status: .active,
            sortOrder: 2,
            createdAt: Date()
        ),
    ]
}

// MARK: - Media Attachment Model

struct MediaAttachment: Identifiable {
    let id = UUID()
    let type: MediaType
    let title: String
    var imageData: Data? = nil
    var locationName: String? = nil
    var duration: TimeInterval? = nil
    let createdAt = Date()

    enum MediaType {
        case photo, video, audio, location
    }
}

// MARK: - Media Attachment Card

struct MediaAttachmentCard: View {
    let attachment: MediaAttachment

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Icon + type label
            HStack(spacing: 6) {
                Image(systemName: iconName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 24, height: 24)
                    .background(iconColor)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                Text(typeLabel)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.dropTextSecondary)
            }
            .padding(.top, 14)
            .padding(.horizontal, 14)

            Spacer(minLength: 8)

            // Content
            Group {
                switch attachment.type {
                case .photo:
                    if let data = attachment.imageData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 90)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .padding(.horizontal, 10)
                    }
                case .audio:
                    // Waveform visualization
                    HStack(spacing: 2) {
                        ForEach(0..<16, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(iconColor.opacity(0.6))
                                .frame(width: 3, height: CGFloat.random(in: 8...30))
                        }
                    }
                    .frame(height: 35)
                    .padding(.horizontal, 14)

                    if let duration = attachment.duration {
                        Text(formatDuration(duration))
                            .font(.system(size: 12))
                            .foregroundColor(.dropTextSecondary)
                            .padding(.horizontal, 14)
                            .padding(.top, 4)
                    }
                case .location:
                    if let name = attachment.locationName {
                        HStack(spacing: 4) {
                            Image(systemName: "mappin")
                                .font(.system(size: 11))
                                .foregroundColor(iconColor)
                            Text(name)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.dropTextPrimary)
                                .lineLimit(2)
                        }
                        .padding(.horizontal, 14)
                    }
                case .video:
                    if let data = attachment.imageData, let uiImage = UIImage(data: data) {
                        ZStack {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 90)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.white)
                                .shadow(radius: 4)
                        }
                        .padding(.horizontal, 10)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 160)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.dropDivider.opacity(0.3), lineWidth: 0.5)
        )
    }

    private var iconName: String {
        switch attachment.type {
        case .photo: return "photo"
        case .video: return "video"
        case .audio: return "waveform"
        case .location: return "mappin.and.ellipse"
        }
    }

    private var typeLabel: String {
        switch attachment.type {
        case .photo: return "Photo"
        case .video: return "Video"
        case .audio: return "Voice Note"
        case .location: return "Location"
        }
    }

    private var iconColor: Color {
        switch attachment.type {
        case .photo: return Color(hex: "4facfe")
        case .video: return Color(hex: "7B61FF")
        case .audio: return Color(hex: "FF6B9D")
        case .location: return Color(hex: "43e97b")
        }
    }

    private var backgroundColor: Color {
        iconColor.opacity(0.06)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Location Picker Sheet (returns location to palette)

struct LocationPickerSheet: View {
    @Binding var attachments: [MediaAttachment]
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedLocation: String? = nil

    private let suggestions = [
        "Current Location",
        "Times Square, New York",
        "Central Park, New York",
        "Brooklyn Bridge",
        "Grand Central Terminal",
        "Shibuya Crossing, Tokyo",
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(suggestions.filter { searchText.isEmpty || $0.localizedCaseInsensitiveContains(searchText) }, id: \.self) { place in
                        Button {
                            selectedLocation = place
                        } label: {
                            HStack {
                                Image(systemName: "mappin.circle.fill")
                                    .foregroundColor(Color(hex: "43e97b"))
                                Text(place)
                                    .foregroundColor(.dropTextPrimary)
                                Spacer()
                                if selectedLocation == place {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.dropAccentSolid)
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search places...")
            .navigationTitle("Add Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") {
                        if let location = selectedLocation {
                            attachments.append(MediaAttachment(
                                type: .location,
                                title: location,
                                locationName: location
                            ))
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedLocation == nil)
                }
            }
        }
    }
}

// MARK: - Audio Recorder Sheet (returns recording to palette)

struct AudioRecorderSheet: View {
    @Binding var attachments: [MediaAttachment]
    @Environment(\.dismiss) private var dismiss
    @State private var isRecording = false
    @State private var recordingTime: TimeInterval = 0
    @State private var timer: Timer?

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // Waveform
                HStack(spacing: 3) {
                    ForEach(0..<20, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(isRecording ? Color(hex: "FF6B9D") : Color.dropDivider)
                            .frame(width: 4, height: CGFloat.random(in: 12...40))
                    }
                }
                .frame(height: 50)

                VStack(spacing: 8) {
                    Text(isRecording ? formatTime(recordingTime) : "Tap to record a voice note")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(isRecording ? Color(hex: "FF6B9D") : .dropTextSecondary)
                }

                // Record button
                Button {
                    if isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                } label: {
                    Circle()
                        .fill(isRecording ? Color(hex: "FF3B30") : Color(hex: "FF6B9D"))
                        .frame(width: 72, height: 72)
                        .overlay {
                            if isRecording {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.white)
                                    .frame(width: 24, height: 24)
                            } else {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 28, height: 28)
                            }
                        }
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .navigationTitle("Voice Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        timer?.invalidate()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if recordingTime > 0 && !isRecording {
                        Button("Add") {
                            attachments.append(MediaAttachment(
                                type: .audio,
                                title: "Voice Note",
                                duration: recordingTime
                            ))
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
        }
    }

    private func startRecording() {
        withAnimation(.spring(response: 0.3)) {
            isRecording = true
            recordingTime = 0
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            recordingTime += 0.1
        }
    }

    private func stopRecording() {
        timer?.invalidate()
        timer = nil
        withAnimation(.spring(response: 0.3)) {
            isRecording = false
        }
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let mins = Int(time) / 60
        let secs = Int(time) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        PaletteView(paletteId: UUID())
            .environment(AppRouter())
            .environment(PaletteStore())
    }
}
