import SwiftUI
import MapKit

// MARK: - Palette Map View

struct PaletteMapView: View {
    let paletteId: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlaceId: UUID?
    @State private var cameraPosition: MapCameraPosition = .automatic

    let places: [MapPlace] = [
        MapPlace(
            id: UUID(),
            name: "Senso-ji Temple",
            coordinate: CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7967),
            area: "Asakusa",
            distance: "2.3 km",
            addedBy: "Sarah"
        ),
        MapPlace(
            id: UUID(),
            name: "Ichiran Ramen",
            coordinate: CLLocationCoordinate2D(latitude: 35.6938, longitude: 139.7035),
            area: "Shibuya",
            distance: "0.8 km",
            addedBy: "Mike"
        ),
        MapPlace(
            id: UUID(),
            name: "Shibuya Crossing",
            coordinate: CLLocationCoordinate2D(latitude: 35.6595, longitude: 139.7004),
            area: "Shibuya",
            distance: "1.2 km",
            addedBy: "You"
        ),
        MapPlace(
            id: UUID(),
            name: "TeamLab",
            coordinate: CLLocationCoordinate2D(latitude: 35.6272, longitude: 139.7840),
            area: "Odaiba",
            distance: "5.4 km",
            addedBy: "Sarah"
        ),
        MapPlace(
            id: UUID(),
            name: "Golden Gai",
            coordinate: CLLocationCoordinate2D(latitude: 35.6938, longitude: 139.7036),
            area: "Shinjuku",
            distance: "0.9 km",
            addedBy: "Mike"
        )
    ]

    init(paletteId: UUID) {
        self.paletteId = paletteId
        // Center map on Tokyo
        let tokyoCenter = CLLocationCoordinate2D(latitude: 35.6762, longitude: 139.6503)
        _cameraPosition = State(initialValue: .region(
            MKCoordinateRegion(
                center: tokyoCenter,
                span: MKCoordinateSpan(latitudeDelta: 0.15, longitudeDelta: 0.15)
            )
        ))
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.dropBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView

                // Map
                mapView

                // Place cards scroll
                placeCardsView

                Spacer()
            }
        }
        .navigationBarHidden(true)
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: DropSpacing.md) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.dropBody)
                    .foregroundColor(.dropTextPrimary)
                    .frame(width: 32, height: 32)
            }

            Text("Tokyo trip 2027")
                .font(.dropTitle2)
                .foregroundColor(.dropTextPrimary)

            Spacer()
        }
        .padding(.horizontal, DropSpacing.screenMargin)
        .padding(.top, DropSpacing.topBarInset)
        .padding(.bottom, DropSpacing.lg)
        .background(Color.dropBackground)
    }

    // MARK: - Map

    private var mapView: some View {
        GeometryReader { geometry in
            Map(position: $cameraPosition) {
                ForEach(places) { place in
                    Annotation(place.name, coordinate: place.coordinate) {
                        MapAnnotationView(
                            isSelected: selectedPlaceId == place.id,
                            addedBy: place.addedBy
                        )
                        .onTapGesture {
                            withAnimation {
                                selectedPlaceId = place.id
                            }
                        }
                    }
                }
            }
            .frame(height: geometry.size.height * 0.6)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Place Cards

    private var placeCardsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DropSpacing.md) {
                ForEach(places) { place in
                    PlaceCardView(
                        place: place,
                        isSelected: selectedPlaceId == place.id
                    )
                    .onTapGesture {
                        withAnimation {
                            selectedPlaceId = place.id
                            // Optionally animate map to location
                            cameraPosition = .region(
                                MKCoordinateRegion(
                                    center: place.coordinate,
                                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                                )
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, DropSpacing.screenMargin)
        }
        .padding(.vertical, DropSpacing.lg)
    }
}

// MARK: - Map Annotation View

struct MapAnnotationView: View {
    let isSelected: Bool
    let addedBy: String

    var body: some View {
        VStack(spacing: 2) {
            // Avatar
            ZStack {
                Circle()
                    .fill(avatarColor(for: addedBy))
                    .frame(width: 24, height: 24)

                Text(String(addedBy.prefix(1)))
                    .font(.dropCaption2)
                    .foregroundColor(.white)
            }

            // Pin
            Image(systemName: "mappin.circle.fill")
                .font(.system(size: 32))
                .foregroundColor(isSelected ? .dropAccentSolid : .dropPurple)
                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        }
    }

    private func avatarColor(for name: String) -> Color {
        switch name {
        case "Sarah": return .dropPurple
        case "Mike": return Color(hex: "FF6B9D")
        default: return .dropAccentSolid
        }
    }
}

// MARK: - Place Card View

struct PlaceCardView: View {
    let place: MapPlace
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DropSpacing.sm) {
            // Image placeholder
            RoundedRectangle(cornerRadius: DropRadius.sm)
                .fill(Color.dropDivider)
                .frame(width: 120, height: 80)
                .overlay(
                    Image(systemName: "photo")
                        .font(.dropTitle3)
                        .foregroundColor(.dropTextSecondary)
                )

            // Place name
            Text(place.name)
                .font(.dropCaption1)
                .foregroundColor(.dropTextPrimary)
                .lineLimit(1)

            // Area + distance
            Text("\(place.area) · \(place.distance)")
                .font(.dropCaption2)
                .foregroundColor(.dropTextSecondary)

            // Avatar indicator
            Circle()
                .fill(avatarColor(for: place.addedBy))
                .frame(width: 8, height: 8)
        }
        .frame(width: 120)
        .padding(DropSpacing.md)
        .background(Color.dropSurface)
        .cornerRadius(DropRadius.sm)
        .dropShadow(.sm)
        .overlay(
            RoundedRectangle(cornerRadius: DropRadius.sm)
                .stroke(isSelected ? Color.dropAccentSolid : Color.clear, lineWidth: 2)
        )
    }

    private func avatarColor(for name: String) -> Color {
        switch name {
        case "Sarah": return .dropPurple
        case "Mike": return Color(hex: "FF6B9D")
        default: return .dropAccentSolid
        }
    }
}

// MARK: - Map Place Model

struct MapPlace: Identifiable {
    let id: UUID
    let name: String
    let coordinate: CLLocationCoordinate2D
    let area: String
    let distance: String
    let addedBy: String
}

// MARK: - Preview

#Preview {
    NavigationStack {
        PaletteMapView(paletteId: UUID())
    }
}
