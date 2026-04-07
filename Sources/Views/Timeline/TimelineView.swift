import SwiftUI

// MARK: - Timeline View (Itinerary Builder)

struct PaletteTimelineView: View {
    let paletteId: UUID
    @Environment(\.dismiss) private var dismiss
    @Environment(PaletteStore.self) private var store

    @State private var selectedDayIndex = 0
    @State private var scheduledItems: [ScheduledItem] = []
    @State private var showTimePicker = false
    @State private var tileToSchedule: Tile?
    @State private var selectedTime = Date()
    @State private var isGeneratingItinerary = false
    @State private var showUnscheduled = true

    private var days: [Date] {
        guard let start = store.currentPalette?.startDate,
              let end = store.currentPalette?.endDate else {
            return [Date()]
        }
        var dates: [Date] = []
        var current = Calendar.current.startOfDay(for: start)
        let endDay = Calendar.current.startOfDay(for: end)
        while current <= endDay {
            dates.append(current)
            current = Calendar.current.date(byAdding: .day, value: 1, to: current)!
        }
        return dates.isEmpty ? [Date()] : dates
    }

    private var currentDay: Date {
        days[safe: selectedDayIndex] ?? Date()
    }

    private var itemsForSelectedDay: [ScheduledItem] {
        scheduledItems
            .filter { Calendar.current.isDate($0.scheduledTime, inSameDayAs: currentDay) }
            .sorted { $0.scheduledTime < $1.scheduledTime }
    }

    private var unscheduledTiles: [Tile] {
        let scheduledTileIds = Set(scheduledItems.map(\.tileId))
        return store.currentTiles.filter { !scheduledTileIds.contains($0.id) }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.dropBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                headerView
                dayPicker

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // Unscheduled tiles section
                        if !unscheduledTiles.isEmpty {
                            unscheduledSection
                        }

                        // Scheduled timeline
                        if itemsForSelectedDay.isEmpty && unscheduledTiles.isEmpty {
                            emptyState
                        } else if !itemsForSelectedDay.isEmpty {
                            scheduledSection
                        }
                    }
                    .padding(.top, DropSpacing.lg)
                    .padding(.bottom, 120)
                }
            }

            // Ben auto-schedule button
            if !store.currentTiles.isEmpty {
                VStack {
                    Spacer()
                    benAutoScheduleButton
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showTimePicker) {
            if let tile = tileToSchedule {
                TimePickerSheet(
                    tile: tile,
                    selectedTime: $selectedTime,
                    day: currentDay,
                    onSchedule: { time in
                        scheduleTile(tile, at: time)
                        showTimePicker = false
                        tileToSchedule = nil
                    },
                    onCancel: {
                        showTimePicker = false
                        tileToSchedule = nil
                    }
                )
                .presentationDetents([.height(340)])
                .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: DropSpacing.md) {
            Button { dismiss() } label: {
                Image("icon-arrow-left")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 20, height: 20)
                    .foregroundColor(.dropTextPrimary)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }

            Text("Itinerary")
                .font(.dropTitle2)
                .foregroundColor(.dropTextPrimary)

            Spacer()
        }
        .padding(.horizontal, DropSpacing.screenMargin)
        .padding(.top, DropSpacing.topBarInset)
        .padding(.bottom, DropSpacing.md)
        .background(Color.dropBackground)
    }

    // MARK: - Day Picker

    private var dayPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                    DayChip(
                        date: day,
                        isSelected: index == selectedDayIndex,
                        itemCount: scheduledItems.filter {
                            Calendar.current.isDate($0.scheduledTime, inSameDayAs: day)
                        }.count
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            selectedDayIndex = index
                        }
                    }
                }
            }
            .padding(.horizontal, DropSpacing.screenMargin)
        }
        .padding(.bottom, DropSpacing.md)
    }

    // MARK: - Unscheduled Section

    private var unscheduledSection: some View {
        VStack(alignment: .leading, spacing: DropSpacing.md) {
            Button {
                withAnimation(.spring(response: 0.3)) {
                    showUnscheduled.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Text("Unscheduled")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color(hex: "AEAEAE"))

                    Text("\(unscheduledTiles.count)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.dropAccentSolid)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.dropAccentSolid.opacity(0.12))
                        .clipShape(Capsule())

                    Spacer()

                    Image(systemName: showUnscheduled ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "AEAEAE"))
                }
            }
            .padding(.horizontal, DropSpacing.screenMargin)

            if showUnscheduled {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(unscheduledTiles) { tile in
                            UnscheduledTileCard(tile: tile) {
                                tileToSchedule = tile
                                selectedTime = Calendar.current.date(
                                    bySettingHour: 10, minute: 0, second: 0, of: currentDay
                                ) ?? currentDay
                                showTimePicker = true
                            }
                        }
                    }
                    .padding(.horizontal, DropSpacing.screenMargin)
                }
            }

            Rectangle()
                .fill(Color.dropDivider)
                .frame(height: 1)
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.top, DropSpacing.sm)
        }
    }

    // MARK: - Scheduled Section

    private var scheduledSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(dayLabel(currentDay))
                .font(.dropCallout)
                .foregroundColor(.dropTextSecondary)
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.bottom, DropSpacing.lg)

            VStack(spacing: DropSpacing.xl) {
                ForEach(Array(itemsForSelectedDay.enumerated()), id: \.element.id) { index, item in
                    if let tile = store.currentTiles.first(where: { $0.id == item.tileId }) {
                        TimelineEntryRow(
                            item: item,
                            tile: tile,
                            isFirst: index == 0,
                            isLast: index == itemsForSelectedDay.count - 1,
                            onRemove: { removeItem(item) }
                        )
                    }
                }
            }
            .padding(.horizontal, DropSpacing.screenMargin)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("No plans yet")
                .font(.dropTitle3)
                .foregroundColor(.dropTextPrimary)

            Text("Add tiles to your palette, then schedule them here to build your itinerary")
                .font(.dropCallout)
                .foregroundColor(.dropTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .padding(.horizontal, DropSpacing.screenMargin)
    }

    // MARK: - Ben Auto-Schedule

    private var benAutoScheduleButton: some View {
        Button {
            generateItinerary()
        } label: {
            HStack(spacing: 10) {
                if isGeneratingItinerary {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.8)
                } else {
                    BenAvatar(size: 24)
                }
                Text(isGeneratingItinerary ? "Building itinerary..." : "Let Ben plan this day")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(LinearGradient.dropPrimary)
            .clipShape(Capsule())
            .shadow(color: Color(hex: "3163CF").opacity(0.4), radius: 12)
        }
        .disabled(isGeneratingItinerary || unscheduledTiles.isEmpty)
        .padding(.bottom, 40)
    }

    // MARK: - Actions

    private func scheduleTile(_ tile: Tile, at time: Date) {
        let item = ScheduledItem(
            id: UUID(),
            tileId: tile.id,
            scheduledTime: time,
            durationMinutes: 60
        )
        withAnimation(.spring(response: 0.3)) {
            scheduledItems.append(item)
        }
    }

    private func removeItem(_ item: ScheduledItem) {
        withAnimation(.spring(response: 0.3)) {
            scheduledItems.removeAll { $0.id == item.id }
        }
    }

    private func generateItinerary() {
        isGeneratingItinerary = true

        Task {
            do {
                let tiles = unscheduledTiles
                let palette = store.currentPalette

                let result = try await AIService.shared.generateItinerary(
                    paletteTitle: palette?.title ?? "",
                    tiles: tiles.map(\.title),
                    date: currentDay
                )

                await MainActor.run {
                    for suggestion in result {
                        if let tile = tiles.first(where: {
                            $0.title.localizedCaseInsensitiveContains(suggestion.tileName) ||
                            suggestion.tileName.localizedCaseInsensitiveContains($0.title)
                        }) {
                            let components = suggestion.time.split(separator: ":")
                            if components.count == 2,
                               let hour = Int(components[0]),
                               let minute = Int(components[1]) {
                                let scheduledTime = Calendar.current.date(
                                    bySettingHour: hour, minute: minute, second: 0, of: currentDay
                                ) ?? currentDay

                                let item = ScheduledItem(
                                    id: UUID(),
                                    tileId: tile.id,
                                    scheduledTime: scheduledTime,
                                    durationMinutes: suggestion.durationMinutes
                                )
                                scheduledItems.append(item)
                            }
                        }
                    }
                    isGeneratingItinerary = false
                }
            } catch {
                print("[Timeline] AI itinerary generation failed: \(error)")
                isGeneratingItinerary = false
            }
        }
    }

    private func dayLabel(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "EEEE, MMMM d"
        return df.string(from: date)
    }
}

// MARK: - Scheduled Item Model

struct ScheduledItem: Identifiable {
    let id: UUID
    let tileId: UUID
    let scheduledTime: Date
    let durationMinutes: Int
}

// MARK: - Day Chip

private struct DayChip: View {
    let date: Date
    let isSelected: Bool
    let itemCount: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(dayOfWeek)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(isSelected ? .white : Color(hex: "AEAEAE"))

                Text(dayNumber)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(isSelected ? .white : .dropTextPrimary)

                if itemCount > 0 {
                    Circle()
                        .fill(isSelected ? Color.white : Color.dropAccentSolid)
                        .frame(width: 5, height: 5)
                } else {
                    Circle()
                        .fill(Color.clear)
                        .frame(width: 5, height: 5)
                }
            }
            .frame(width: 52, height: 72)
            .background(isSelected ? LinearGradient.dropPrimary : LinearGradient(colors: [Color.dropSurface], startPoint: .top, endPoint: .bottom))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.clear : Color.dropDivider, lineWidth: 1)
            )
        }
    }

    private var dayOfWeek: String {
        let df = DateFormatter()
        df.dateFormat = "EEE"
        return df.string(from: date).uppercased()
    }

    private var dayNumber: String {
        let df = DateFormatter()
        df.dateFormat = "d"
        return df.string(from: date)
    }
}

// MARK: - Unscheduled Tile Card

private struct UnscheduledTileCard: View {
    let tile: Tile
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                AIImageView(
                    prompt: "A single \(tile.title) object on a clean white background, product photography style, centered, white outline stroke around the object, sticker aesthetic",
                    cacheKey: "tile-\(tile.id.uuidString)"
                )
                .frame(width: 100, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                Text(tile.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.dropTextPrimary)
                    .lineLimit(1)

                if let category = tile.category {
                    Text(category)
                        .font(.system(size: 11))
                        .foregroundColor(.dropTextSecondary)
                }
            }
            .frame(width: 100)
        }
    }
}

// MARK: - Timeline Entry Row

private struct TimelineEntryRow: View {
    let item: ScheduledItem
    let tile: Tile
    let isFirst: Bool
    let isLast: Bool
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: DropSpacing.lg) {
            // Time label
            Text(timeString)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.dropTextSecondary)
                .frame(width: 56, alignment: .trailing)

            // Timeline connector
            ZStack(alignment: .top) {
                if !isLast {
                    Rectangle()
                        .fill(Color.dropDivider)
                        .frame(width: 2)
                        .offset(y: 12)
                }
                Circle()
                    .fill(Color.dropAccentSolid)
                    .frame(width: 10, height: 10)
                    .padding(.top, 8)
            }
            .frame(width: 10)

            // Card
            HStack(spacing: DropSpacing.md) {
                AIImageView(
                    prompt: "A single \(tile.title) object on a clean white background, product photography style",
                    cacheKey: "tile-\(tile.id.uuidString)"
                )
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: DropRadius.sm))

                VStack(alignment: .leading, spacing: 4) {
                    Text(tile.title)
                        .font(.dropTitle3)
                        .foregroundColor(.dropTextPrimary)

                    HStack(spacing: 6) {
                        if let category = tile.category {
                            Text(category)
                                .font(.system(size: 12))
                                .foregroundColor(.dropTextSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.dropBackground)
                                .clipShape(Capsule())
                        }
                        Text("\(item.durationMinutes) min")
                            .font(.system(size: 12))
                            .foregroundColor(.dropTextSecondary)
                    }
                }

                Spacer()

                Button(action: onRemove) {
                    Image("icon-xmark")
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 10, height: 10)
                        .foregroundColor(.dropTextSecondary)
                        .frame(width: 28, height: 28)
                        .background(Color.dropBackground)
                        .clipShape(Circle())
                }
            }
            .padding(DropSpacing.md)
            .background(Color.dropSurface)
            .clipShape(RoundedRectangle(cornerRadius: DropRadius.md))
            .dropShadow(.sm)
        }
    }

    private var timeString: String {
        let df = DateFormatter()
        df.dateFormat = "h:mm a"
        return df.string(from: item.scheduledTime)
    }
}

// MARK: - Time Picker Sheet

private struct TimePickerSheet: View {
    let tile: Tile
    @Binding var selectedTime: Date
    let day: Date
    let onSchedule: (Date) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: DropSpacing.lg) {
            Text("Schedule \"\(tile.title)\"")
                .font(.dropTitle3)
                .foregroundColor(.dropTextPrimary)
                .padding(.top, DropSpacing.lg)

            DatePicker(
                "Time",
                selection: $selectedTime,
                displayedComponents: .hourAndMinute
            )
            .datePickerStyle(.wheel)
            .labelsHidden()

            HStack(spacing: DropSpacing.md) {
                Button(action: onCancel) {
                    Text("Cancel")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.dropTextSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Color.dropSurface)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.dropDivider, lineWidth: 1))
                }

                Button { onSchedule(selectedTime) } label: {
                    Text("Schedule")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(LinearGradient.dropPrimary)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, DropSpacing.screenMargin)
            .padding(.bottom, DropSpacing.lg)
        }
    }
}

// MARK: - Safe Array Subscript

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        PaletteTimelineView(paletteId: UUID())
            .environment(PaletteStore())
    }
}
