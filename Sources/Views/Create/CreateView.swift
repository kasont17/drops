import SwiftUI
import PhotosUI
import MapKit

struct CreateView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var inputText: String = ""
    @FocusState private var isInputFocused: Bool
    @State private var showPhotoPicker = false
    @State private var showAudioRecorder = false
    @State private var showLocationPicker = false
    @State private var selectedPhotos: [PhotosPickerItem] = []

    var body: some View {
        ZStack {
            // Background - tap to dismiss keyboard
            Color.dropBackground.ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    if isInputFocused {
                        isInputFocused = false
                    }
                }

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
                    .frame(height: isInputFocused ? 24 : 60)

                // Title area
                VStack(spacing: 12) {
                    Text("What are you planning?")
                        .font(.system(size: 14, weight: .light))
                        .foregroundColor(Color(hex: "AEAEAE"))

                    // Large input field
                    TextField("", text: $inputText, axis: .vertical)
                        .font(.system(size: 28, weight: .medium))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .tint(.dropAccentSolid)
                        .focused($isInputFocused)
                        .lineLimit(1...3)
                        .padding(.horizontal, 48)
                }

                Spacer()

                // Media pills (visible when keyboard is up)
                // Icons are partially cropped at the bottom, fading into the keyboard
                if isInputFocused {
                    VStack(spacing: 0) {
                        MediaPillsView(
                            onAudioTap: { showAudioRecorder = true },
                            onPhotosTap: { showPhotoPicker = true },
                            onLocationTap: { showLocationPicker = true }
                        )
                        .padding(.top, 40)
                    }
                    .frame(height: 260, alignment: .top)
                    .clipped()
                    .mask(
                        VStack(spacing: 0) {
                            Color.black
                                .frame(height: 160)
                            LinearGradient(
                                colors: [.black, .black.opacity(0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 60)
                        }
                    )
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                // Continue button (visible when not focused and has text)
                if !isInputFocused && !inputText.isEmpty {
                    Button {
                        router.navigate(to: .createDates(title: inputText))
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
                    .padding(.bottom, 60)
                    .transition(.opacity)
                }
            }
        }
        .navigationBarHidden(true)
        .animation(.easeInOut(duration: 0.3), value: isInputFocused)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isInputFocused = true
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotos, maxSelectionCount: 10, matching: .any(of: [.images, .videos]))
        .sheet(isPresented: $showLocationPicker) {
            LocationPickerView()
        }
        .sheet(isPresented: $showAudioRecorder) {
            AudioRecorderView()
        }
    }
}

// MARK: - Media Pills

struct MediaPillsView: View {
    var onAudioTap: () -> Void = {}
    var onPhotosTap: () -> Void = {}
    var onLocationTap: () -> Void = {}

    var body: some View {
        // Align to top so labels are fully visible, icons get cropped at bottom
        HStack(alignment: .top, spacing: -32) {
            MediaPill(
                title: "Audio",
                rotation: -12,
                imageName: "media-audio",
                action: onAudioTap
            )

            MediaPill(
                title: "Media",
                rotation: 0,
                imageName: "media-photos",
                hasBackground: true,
                isWide: true,
                action: onPhotosTap
            )
            .offset(y: -8)
            .zIndex(1)

            MediaPill(
                title: "Location",
                rotation: 12,
                imageName: "media-location",
                action: onLocationTap
            )
        }
    }
}

struct MediaPill: View {
    let title: String
    let rotation: Double
    let imageName: String
    var hasBackground: Bool = false
    var isWide: Bool = false
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            VStack(spacing: 11) {
                // Label pill
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(hex: "262637"))
                    .clipShape(Capsule())

                // Image with optional background card
                ZStack {
                    if hasBackground {
                        // Background rotated card — tilted left, offset left
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(hex: "E1DFDF"))
                            .frame(width: 93, height: 93)
                            .rotationEffect(.degrees(-8))
                            .offset(x: -10, y: -4)
                    }

                    // Main image card
                    Image(imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 93, height: 93)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.white, lineWidth: hasBackground ? 4 : 0)
                        )
                }
                .frame(width: 100, height: 105)
            }
            .frame(width: isWide ? 154 : 120)
            .rotationEffect(.degrees(rotation))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Location Picker (Map)

struct LocationPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    )
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Map(position: $cameraPosition)
                    .ignoresSafeArea(edges: .bottom)

                // Search bar
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14))
                        .foregroundColor(.dropTextSecondary)
                    TextField("Search places...", text: $searchText)
                        .font(.system(size: 15))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .navigationTitle("Pick a Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Audio Recorder (placeholder)

struct AudioRecorderView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isRecording = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // Waveform placeholder
                HStack(spacing: 3) {
                    ForEach(0..<20, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(isRecording ? Color.dropAccentSolid : Color.dropDivider)
                            .frame(width: 4, height: CGFloat.random(in: 12...40))
                    }
                }
                .frame(height: 50)

                Text(isRecording ? "Recording..." : "Tap to record a voice note")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(isRecording ? .dropAccentSolid : .dropTextSecondary)

                // Record button
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        isRecording.toggle()
                    }
                } label: {
                    Circle()
                        .fill(isRecording ? Color.dropError : Color.dropAccentSolid)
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
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if isRecording {
                        Button("Done") {
                            isRecording = false
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
        }
    }
}
