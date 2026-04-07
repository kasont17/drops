import SwiftUI

struct CreateDatesView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    let paletteTitle: String

    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var needsEndDate: Bool? = nil
    @State private var showEndDate = false
    @State private var selecting: DateField = .start

    enum DateField {
        case start, end
    }

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd MMM yyyy"
        return f
    }()

    private let ai = AIService.shared

    var body: some View {
        ZStack {
            Color.dropBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Back button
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

                // Calendar card — centered on screen
                VStack(spacing: 0) {
                    // Header text
                    VStack(spacing: 8) {
                        Text("When's \(paletteTitle) happening?")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.dropTextPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 16)

                        // Selected date display
                        if showEndDate {
                            HStack(spacing: 8) {
                                Button {
                                    withAnimation { selecting = .start }
                                } label: {
                                    Text(dateFormatter.string(from: startDate))
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(selecting == .start ? .dropAccentSolid : Color(hex: "AEAEAE"))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(selecting == .start ? Color.dropAccentSolid.opacity(0.1) : Color.clear)
                                        .clipShape(Capsule())
                                }

                                Text("-")
                                    .font(.system(size: 15, weight: .light))
                                    .foregroundColor(Color(hex: "AEAEAE"))

                                Button {
                                    withAnimation { selecting = .end }
                                } label: {
                                    Text(dateFormatter.string(from: endDate))
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(selecting == .end ? .dropAccentSolid : Color(hex: "AEAEAE"))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(selecting == .end ? Color.dropAccentSolid.opacity(0.1) : Color.clear)
                                        .clipShape(Capsule())
                                }
                            }
                        } else {
                            Text(dateFormatter.string(from: startDate))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.dropAccentSolid)
                        }

                        // Add end date prompt
                        if needsEndDate == true && !showEndDate {
                            Button {
                                withAnimation(.spring(response: 0.3)) {
                                    showEndDate = true
                                    selecting = .end
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                        .font(.system(size: 11))
                                    Text("Add end date")
                                        .font(.system(size: 13, weight: .medium))
                                }
                                .foregroundColor(.dropAccentSolid)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(.top, 24)
                    .padding(.bottom, 8)

                    // Native date picker
                    DatePicker(
                        "",
                        selection: (showEndDate && selecting == .end) ? $endDate : $startDate,
                        in: (showEndDate && selecting == .end) ? startDate... : Date()...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .tint(.dropAccentSolid)
                    .padding(.horizontal, 12)
                    .onChange(of: startDate) { _, newValue in
                        if endDate < newValue {
                            endDate = newValue
                        }
                    }
                    .padding(.bottom, 12)
                }
                .background(Color.dropSurface)
                .clipShape(RoundedRectangle(cornerRadius: DropRadius.lg))
                .dropShadow(.md)
                .padding(.horizontal, DropSpacing.screenMargin)

                Spacer()

                // Continue button
                Button {
                    router.navigate(to: .createDetails(
                        title: paletteTitle,
                        startDate: startDate,
                        endDate: showEndDate ? endDate : startDate
                    ))
                } label: {
                    Text("Continue")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 48)
                        .padding(.vertical, 16)
                        .background(LinearGradient.dropPrimary)
                        .clipShape(Capsule())
                        .shadow(color: Color(hex: "3163CF").opacity(0.4), radius: 12)
                }
                .padding(.bottom, 40)
            }
        }
        .navigationBarHidden(true)
        .task {
            await checkIfNeedsEndDate()
        }
    }

    // MARK: - AI decides if end date is needed

    private func checkIfNeedsEndDate() async {
        do {
            let response = try await ai.chat(messages: [
                AIService.ChatMessage(
                    role: "system",
                    content: "You decide if an activity needs an end date. Reply ONLY 'yes' or 'no'. Multi-day trips, vacations, festivals = yes. Single meals, events, hangouts = no."
                ),
                AIService.ChatMessage(
                    role: "user",
                    content: "Does '\(paletteTitle)' need an end date?"
                )
            ])

            let answer = response.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            await MainActor.run {
                withAnimation {
                    needsEndDate = answer.contains("yes")
                    if needsEndDate == true {
                        showEndDate = true
                    }
                }
            }
        } catch {
            await MainActor.run {
                needsEndDate = true
            }
        }
    }
}
