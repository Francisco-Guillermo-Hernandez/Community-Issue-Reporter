//
//  MapPickerView.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 23/2/26.
//

import SwiftUI
import CoreLocation
import MapKit

enum MapModeOption: String, CaseIterable, Identifiable {
    case standard
    case imagery
    case hybrid
    
    var id: String { rawValue }
    
    var description: String {
        switch self {
            case .standard: return String(localized: "Standard")
            case .imagery: return String(localized: "Satellite")
            case .hybrid: return String(localized: "Hybrid")
        }
    }
}

typealias OnConfirm = ((Coordinate, Locator) -> Void)?

struct MapPickerView: View {
    @Binding var coordinate: Coordinate
    @Binding var locator: Locator
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var cameraPosition: MapCameraPosition
    @State private var selectedCoordinate: CLLocationCoordinate2D
    @State private var searchText: String
    @State private var hasCenteredOnUser: Bool
    @State private var locationManager = LocationManager()
    @State private var searchCompleter = SearchCompleter()
    @State private var spotsController = ReportSpotsController()
    @FocusState private var isSearchFocused: Bool
    
    @State private var address: String
    @State private var isSearchActive: Bool = false
    @State private var showTraffic: Bool = false
    @State private var showLabels: Bool = true
    @State private var notAllowedCountry: Bool = false
    @State private var isAwaitingLocation: Bool = false
    @State private var selectedMode: MapModeOption = .standard
    @Environment(\.dismissSearch) private var dismissSearch
    
    private let span = MKCoordinateSpan(latitudeDelta: 0.00088, longitudeDelta: 0.00088)
    
    var onConfirm: OnConfirm
    var onChange: (ChangeLocationType) -> Void
    
    init(coordinate: Binding<Coordinate>,
         locator: Binding<Locator>,
         onConfirm: OnConfirm = nil, onChange: @escaping @Sendable (ChangeLocationType) -> Void) {
    
        self._coordinate = coordinate
        self._locator = locator
        self.onConfirm = onConfirm
        self.onChange = onChange
        self.selectedCoordinate = getLocation(coordinate)
        self.searchText = ""
        self.address = ""
        self.hasCenteredOnUser = false
        self.cameraPosition = .region(
            MKCoordinateRegion(
                center: getLocation(coordinate),
                span: span
            )
        )
    }

    private var mapStyle: MapStyle {
            switch selectedMode {
            case .standard:
                return .standard(showsTraffic: showTraffic)
            case .imagery:
                return .imagery
            case .hybrid:
                return .hybrid(showsTraffic: showTraffic)
            }
        }
        
    
    var body: some View {
        NavigationStack {
            VStack {
                
                Picker("Map Mode", selection: $selectedMode) {
                    ForEach(MapModeOption.allCases) { mode in
                        Text(mode.description).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .accessibilityIdentifier("MapModePicker")
                
                ZStack {
                    Map(position: $cameraPosition) {
                        ReportSpotPins(spots: spotsController.spots)
                        UserAnnotation()
                    }
                    .mapStyle(mapStyle)
                    /// Same margin on both sides: otherwise the center of the map moves away from the marker
                    .contentMargins(.horizontal, 32, for: .scrollContent)
                    .allowsHitTesting(true)
                    .onMapCameraChange { context in
                        selectedCoordinate = context.camera.centerCoordinate
                        locator.cityId = ""
                        ReportDataModel.shared.locator.cityId = ""
                        handleMapMovement(center: context.camera.centerCoordinate)
                        spotsController.mapDidMove(
                            to: context.camera.centerCoordinate,
                            span: context.region.span,
                            modifying: ReportDataModel.shared.report.id
                        )
                    }
                    .onMapCameraChange(frequency: .onEnd) { context in
                        // onChange will be called when handleMapMovement finishes
                    }
                    .task {
                        self.isSearchFocused = false
                    }
                    .searchable(text: $searchText,  isPresented: $isSearchActive,  prompt: "Search a place")
                    .searchFocused($isSearchFocused)
                    .onChange(of: searchText) { _, newValue in
                        searchCompleter.update(query: newValue, region: currentRegion(c: cameraPosition))
                    }
                    .onChange(of: locationManager.lastLocation) { _, newLocation in
                        if isAwaitingLocation, newLocation != nil {
                            centerOnUser()
                        }
                    }
                    .alert(String(localized: "Out of bounds"), isPresented: $notAllowedCountry) {
                        Button(String(localized: "OK"), role: .close) {
                            cameraPosition = AuthViewModel.shared.cameraPosition
                            notAllowedCountry = false
                        }
                    } message: {
                        Text(String(localized: "This country is not supported at the moment."))
                    }
                    
                    centerMarker
                    mapControls
                }
                .existingReportTip(spotsController, offset: 32)
            }
            .overlay {
                if isSearchFocused {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .ignoresSafeArea(edges: .all)
                        .overlay {
                            SuggestionsResultList(
                                searchText: $searchText,
                                searchCompleter: searchCompleter,
                                applySuggestion: { suggestion in
                                    applySuggestion(suggestion)
                                }
                            )
                        }
                }
            }
            .interactiveDismissDisabled()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onConfirm?(
                            Coordinate(
                                lat: selectedCoordinate.latitude,
                                lng: selectedCoordinate.longitude
                            ),
                            locator
                        )
                        dismiss()
                    } label: {
                        Label("Submit", systemImage: "checkmark")
                    }
                }
            }
            .navigationTitle("Location")
            .navigationSubtitle("Move the map where you want to report the issue")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    ///
    private func applySuggestion(_ suggestion: SearchSuggestion) {
        searchText = suggestion.title
        performSearch(with: suggestion.completion)
        self.isSearchFocused.toggle()
        self.isSearchActive.toggle()
        dismissSearch()
    }
   
    private var centerMarker: some View {
        Image(systemName: "dot.scope")
            .font(.system(size: 50, ))
            .foregroundStyle(Color.accentColor)
            .symbolEffect(.breathe.pulse.wholeSymbol, options: .repeat(.continuous))
            .accessibilityHidden(true)
    }

    private var mapControls: some View {
        VStack(spacing: 16) {
            Button {
                centerOnUser()
            } label: {
                Image(systemName: "location")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color.black.opacity(0.001))
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
            .accessibilityLabel("Center on user location")
            
            Button {
                zoomIn()
            } label: {
                Image(systemName: "plus.magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color.black.opacity(0.001))
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
            .accessibilityLabel("Zoom in")
            
            
            Button {
                zoomOut()
            } label: {
                Image(systemName: "minus.magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color.black.opacity(0.001))
            }
            .frame(width: 36, height: 36)
            .buttonStyle(.plain)
            .accessibilityLabel("Zoom out")
        }
        .foregroundStyle(Color.primary)
        .padding(10)
        .optionalGlassWithShape(colorScheme, shape: .capsule)
        .padding(.trailing, 16)
        .padding(.top, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    private func zoomIn() {
        zoom(by: 0.5)
    }
    
    private func zoomOut() {
        zoom(by: 2.0)
    }
    
    private func zoom(by factor: CLLocationDegrees) {
        let minimumDelta: CLLocationDegrees = 0.00005
        let maximumDelta: CLLocationDegrees = 120.0
        let fallbackRegion = MKCoordinateRegion(
            center: selectedCoordinate,
            span: span
        )
        let currentRegion = cameraPosition.region ?? fallbackRegion
        
        let latitudeDelta = min(max(currentRegion.span.latitudeDelta * factor, minimumDelta), maximumDelta)
        let longitudeDelta = min(max(currentRegion.span.longitudeDelta * factor, minimumDelta), maximumDelta)
        
        let span = MKCoordinateSpan(latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta)
        cameraPosition = .region(
            MKCoordinateRegion(
                center: currentRegion.center,
                span: span
            )
        )
    }
    
    private func performSearch(with completion: MKLocalSearchCompletion) {
        let request = MKLocalSearch.Request(completion: completion)
        request.region = currentRegion(c: cameraPosition)

        let search = MKLocalSearch(request: request)
        search.start { response, _ in
            guard let item = response?.mapItems.first else { return }
            let coordinate = item.location.coordinate
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.00445, longitudeDelta: 0.00445)
                )
            )
        }
    }

    @State private var geocodeTask: Task<Void, Never>?
    
    private func centerOnUser() {
        if let lastLocation = locationManager.lastLocation {
            isAwaitingLocation = false
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: lastLocation.coordinate,
                    span: span
                )
            )
            selectedCoordinate = lastLocation.coordinate
            locator.cityId = ""
            ReportDataModel.shared.locator.cityId = ""
            handleMapMovement(center: lastLocation.coordinate)
        } else {
            isAwaitingLocation = true
            locationManager.requestAuthorization()
        }
    }
    
    private func handleMapMovement(center: CLLocationCoordinate2D) {
          let location = CLLocation(latitude: center.latitude, longitude: center.longitude)

          geocodeTask?.cancel()
          geocodeTask = Task {
              try? await Task.sleep(for: .milliseconds(500))
              guard !Task.isCancelled else { return }
              guard let request = MKReverseGeocodingRequest(location: location) else { return }
              let mapItems = try? await request.mapItems
              guard !Task.isCancelled else { return }
              guard let mapItem = mapItems?.first else { return }
              
              let address = mapItem.address?.fullAddress ??  mapItem.address?.shortAddress ?? "Unknown"
              
              let country = mapItem.addressRepresentations?.region?.identifier ?? "SV"
              
              let isAllowedCountry = isAllowedCountry(country)
              
              notAllowedCountry = !isAllowedCountry
              
              var cityName = mapItem.addressRepresentations?.cityName ?? "San Salvador"
              
              
              /// Workaround
              /// Rename the city name because in Apple Maps is Wrong!
              if cityName == "Sesuntepeque" {
                  cityName = "Sensuntepeque"
              }
              
              if cityName == "Unión" || cityName == "Union" {
                  cityName = "La Unión"
              }
              
              var newLocator = LocatorDAO.shared.findBy(countryCode: country, cityName: cityName )
              if newLocator.cityId.isEmpty {
                  newLocator = LocatorDAO.shared.findByNearest(countryCode: country, lat: location.coordinate.latitude, lng: location.coordinate.longitude)
              }
              newLocator.address = address
              
              await MainActor.run {
                  self.locator = newLocator
                  ReportDataModel.shared.updateLocator(with: newLocator)
                  dump(newLocator)
                  self.onChange(.user)
              }
          }
      }
}

func getLocation(_ coordinate: Binding<Coordinate>) -> CLLocationCoordinate2D {
    return CLLocationCoordinate2D(
        latitude: coordinate.wrappedValue.lat,
        longitude: coordinate.wrappedValue.lng
    )
}

func getLocation(c coordinate: Coordinate) -> CLLocationCoordinate2D {
    return CLLocationCoordinate2D(
        latitude: coordinate.lat,
        longitude: coordinate.lng
    )
}

#Preview {
    @Previewable @State var coordinate: Coordinate = .init(lat: 13.6929, lng: -89.2182)
    @Previewable @State var locator: Locator = .init()
    MapPickerView(coordinate: $coordinate, locator: $locator, onChange: { _ in
        
    })

}
