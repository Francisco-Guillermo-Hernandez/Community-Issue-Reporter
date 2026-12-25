//
//  MapExplorerController.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 5/7/26.
//

import Foundation
import Observation
import CoreLocation
import MapKit
import SwiftUI

@Observable
@MainActor
final class MapExplorerController {
    static let shared = MapExplorerController()
    var authViewModel: AuthViewModel?
    var settings: SettingsStore?
    /// The reports listed by the backend.
    var reports: [MapExplorerReport] = [] {
        didSet {
            /// Once a report is listed, the backend decides when it is shown.
            guard !recentReports.isEmpty else { return }
            let listed = Set(reports.map(\.id))
            recentReports.removeAll { listed.contains($0.id) }
        }
    }
    /// Reports just sent from this device. The backend doesn't list them until they are
    /// validated: without them on the map, the same problem could be reported twice.
    private(set) var recentReports: [MapExplorerReport] = []
    /// The recent ones are shown whatever the filter is.
    var visibleReports: [MapExplorerReport] { reports + recentReports }
    var hasCenteredOnUser = false
    var searchText = ""
    var selectedStatuses: Set<IssueStatus> = Set(IssueStatus.allCases)
    var searchMarker: IssueMarker?
    var locationManager = LocationManager()
    var showSearchOverlay = false
    var showUserProfileOverlay = false
    var showDetailView = false
    var isPresented = false
    var selectedPlaceID: String?
    var expandedItem: MapExplorerReport?
    var selection: String = "" {
        didSet {
            Task {
                await loadReports()
            }
        }
    }
    var isSearchExpanded: Bool = false
    var isSearchActivated: Bool = false
    var searchItems: [String] = []
    var isAwaitingLocation = false
    
    init() {
        self.searchItems = [
            IssueStatus.confirmed.title,
            IssueStatus.inProgress.title,
            IssueStatus.fixed.title,
            IssueStatus.petitionToSign.title,
            IssueStatus.assigned.title,
        ]
    }
    
    // MARK: - Recent reports
    
    /// - Parameter id: the recent report it takes the place of, e.g. the one shown while
    /// this was being sent.
    func showRecent(_ report: MapExplorerReport, replacing id: String? = nil) {
        recentReports.removeAll { $0.id == report.id || $0.id == id }
        guard !reports.contains(where: { $0.id == report.id }) else { return }
        recentReports.append(report)
    }
    
    /// Does nothing when the report is not a recent one.
    func updateRecent(_ report: MapExplorerReport) {
        guard let index = recentReports.firstIndex(where: { $0.id == report.id }) else { return }
        recentReports[index] = report
    }
    
    func removeRecent(_ id: String) {
        recentReports.removeAll { $0.id == id }
    }
    
    func hasRecentReport(at coordinate: Coordinate) -> Bool {
        recentReports.contains { $0.lat == coordinate.lat && $0.lng == coordinate.lng }
    }
    
    private var currentFetchID = UUID()
    
    func loadReports() async {
        guard let authViewModel = authViewModel else { return }
        
        let fetchID = UUID()
        self.currentFetchID = fetchID
        
        let statusIds = self.selection.isEmpty 
            ? [
                IssueStatus.confirmed.identifier,
                IssueStatus.inProgress.identifier,
                IssueStatus.fixed.identifier,
                IssueStatus.petitionToSign.identifier,
                IssueStatus.assigned.identifier,
            ]
            : IssueStatus.allCases.filter { $0.title == self.selection }.map(\.identifier)
        
        let query = MapExplorerQueryParams(
            lat: authViewModel.cameraPosition.region?.center.latitude ?? authViewModel.selectedCity?.coordinates.lat ?? 13.868268,
            lng: authViewModel.cameraPosition.region?.center.longitude ?? authViewModel.selectedCity?.coordinates.lng ?? -89.850968,
            radius: 600,
            issueTypeIds: [1],
            severityIds: [1],
            statusIds: statusIds
        )
        
        do {
            let stream = MapExplorerRepository.shared.listReportsStream(
                for: query,
                countryCode: .SV,
                cityId: authViewModel.selectedCity?.cityId ?? "1"
            )
            for try await fetchedReports in stream {
                guard self.currentFetchID == fetchID else { break }
                self.reports = fetchedReports
            }
        } catch CommonIntercommunicationErrors.invalidPetition(let code) {
            Toast.shared.show(message: String(localized: "Invalid request (\(code))"), type: .error)
        } catch CommonIntercommunicationErrors.notFound {
            Toast.shared.show(message: String(localized: "Reports not found"), type: .error)
        } catch CommonIntercommunicationErrors.serverError(let code) {
            Toast.shared.show(message: String(localized: "Server error (\(code))"), type: .error)
        } catch CommonIntercommunicationErrors.networkError(let message) {
            Toast.shared.show(message: String(localized: "Network error: \(message)"), type: .error)
        } catch CommonIntercommunicationErrors.genericError(_) {
//            Toast.shared.show(message: String(localized: "Error: \(message)"), type: .error)
        } catch {
            print(error)
            Toast.shared.show(message: String(localized: "An unexpected error occurred"), type: .error)
        }
    }
    
    func loadReportsWith(_ coordinates: CLLocationCoordinate2D) async {
        let fetchID = UUID()
        self.currentFetchID = fetchID
        
        let statusIds = self.selection.isEmpty 
            ? IssueStatus.allCases.map(\.identifier)
            : IssueStatus.allCases.filter { $0.title == self.selection }.map(\.identifier)
            
        do {
            let query = MapExplorerQueryParams(
                lat: coordinates.latitude,
                lng: coordinates.longitude,
                radius: 300,
                issueTypeIds: IssueTypes.allCases.compactMap(\.identifier),
                severityIds: Severity.allCases.compactMap(\.identifier),
                statusIds: statusIds
            )
            
            #if DEBUG
            print("[QUERY] : debugging")
            dump(query)
            
            #endif
            
            let stream = MapExplorerRepository.shared.listReportsStream(
                for: query,
                countryCode: .SV,
                cityId: authViewModel?.selectedCity?.cityId ?? "1"
            )
            for try await fetchedReports in stream {
                guard self.currentFetchID == fetchID else { break }
                self.reports = fetchedReports
            }
        } catch CommonIntercommunicationErrors.invalidPetition(let code) {
            Toast.shared.show(message: String(localized: "Invalid request (\(code))"), type: .error)
        } catch CommonIntercommunicationErrors.notFound {
            Toast.shared.show(message: String(localized: "Reports not found"), type: .error)
        } catch CommonIntercommunicationErrors.serverError(let code) {
            Toast.shared.show(message: String(localized: "Server error (\(code))"), type: .error)
        } catch CommonIntercommunicationErrors.networkError(let message) {
            Toast.shared.show(message: String(localized: "Network error: \(message)"), type: .error)
        } catch CommonIntercommunicationErrors.genericError(let message) {
            Toast.shared.show(message: String(localized: "Error: \(message)"), type: .error)
        } catch {
            print(error)
            Toast.shared.show(message: String(localized: "An unexpected error occurred"), type: .error)
        }
    }
    
    var searchedReportOverview: MapExplorerReport?
    
    func searchReport(by id: String) async {
        do {
            let result = try await MapExplorerRepository.shared.report(id, countryCode: .SV, cityId: "")
            self.searchedReportOverview = result
            
            if let authViewModel = authViewModel {
                authViewModel.cameraPosition = .region(
                    MKCoordinateRegion(
                        center: result.clLocation,
                        span: MKCoordinateSpan(latitudeDelta: 0.009, longitudeDelta: 0.009)
                    )
                )
            }
        } catch CommonIntercommunicationErrors.invalidPetition(let code) {
            self.searchedReportOverview = nil
            Toast.shared.show(message: String(localized: "Invalid request (\(code))"), type: .error)
        } catch CommonIntercommunicationErrors.notFound {
            self.searchedReportOverview = nil
            Toast.shared.show(message: String(localized: "Report not found"), type: .error)
        } catch CommonIntercommunicationErrors.serverError(let code) {
            self.searchedReportOverview = nil
            Toast.shared.show(message: String(localized: "Server error (\(code))"), type: .error)
        } catch CommonIntercommunicationErrors.networkError(let message) {
            self.searchedReportOverview = nil
            Toast.shared.show(message: String(localized: "Network error: \(message)"), type: .error)
        } catch CommonIntercommunicationErrors.genericError(let message) {
            self.searchedReportOverview = nil
            Toast.shared.show(message: String(localized: "Error: \(message)"), type: .error)
        } catch {
            print("Failed to fetch report overview: \(error)")
            self.searchedReportOverview = nil
            Toast.shared.show(message: String(localized: "An unexpected error occurred"), type: .error)
        }
    }
    
    func performSearch() {
        guard let authViewModel = authViewModel, let settings = settings else { return }
        let countryName = settings.countryCodeIso.countryName
        let targetCountry = countryName.isEmpty ? "El Salvador" : countryName
        
        print(countryName)
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        request.region = currentRegion(c: authViewModel.cameraPosition)
        
        let search = MKLocalSearch(request: request)
        search.start { [weak self] response, _ in
            guard let self = self else { return }
            guard let item = response?.mapItems.first(where: { item in
                if let identifier = item.addressRepresentations?.region?.identifier {
                    if identifier.localizedCaseInsensitiveCompare(self.settings?.countryCodeIso.rawValue ?? "") == .orderedSame {
                        return true
                    }
                }
                if let regionName = item.addressRepresentations?.regionName {
                    if regionName.localizedCaseInsensitiveContains(targetCountry) {
                        return true
                    }
                }
                return false
            }) else { return }
            
            let coordinate = item.location.coordinate
            let address = item.address?.fullAddress ?? item.address?.shortAddress ?? "Unknown"
            self.searchMarker = IssueMarker(
                id: UUID().uuidString, 
                title: item.name ?? String(localized: "Result"),
                description: "",
                status: 1,
                coordinate: coordinate,
                issueType: 1,
                severity: 1,
                matterToSolveId: 1,
                address: address
            )
            self.authViewModel?.cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
                )
            )
        }
    }
    
    func performSearch(with completion: MKLocalSearchCompletion) {
        guard let authViewModel = authViewModel, let settings = settings else { return }
        let countryName = settings.countryCodeIso.countryName
        let targetCountry = countryName.isEmpty ? "El Salvador" : countryName
        
        let request = MKLocalSearch.Request(completion: completion)
        request.region = currentRegion(c: authViewModel.cameraPosition)
        
        let search = MKLocalSearch(request: request)
        search.start { [weak self] response, _ in
            guard let self = self else { return }
            guard let item = response?.mapItems.first(where: { item in
                if let identifier = item.addressRepresentations?.region?.identifier {
                    if identifier.localizedCaseInsensitiveCompare(self.settings?.countryCodeIso.rawValue ?? "") == .orderedSame {
                        return true
                    }
                }
                if let regionName = item.addressRepresentations?.regionName {
                    if regionName.localizedCaseInsensitiveContains(targetCountry) {
                        return true
                    }
                }
                return false
            }) else { return }
            
            let coordinate = item.location.coordinate
            let address = item.address?.fullAddress ?? item.address?.shortAddress ?? "Unknown"
            
            self.searchMarker = IssueMarker(
                id: UUID().uuidString,
                title: item.name ?? String(localized: "Result"),
                description: "",
                status: 1,
                coordinate: coordinate, 
                issueType: 1,
                severity: 1,
                matterToSolveId: 1,
                address: address
            )
            
            self.authViewModel?.cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(
                        latitudeDelta: 0.009769149244501563,
                        longitudeDelta: 0.006849679212379556
                    )
                )
            )
            
            Task {
                await self.loadReportsWith(coordinate)
            }
        }
    }
    
    func applySuggestion(_ suggestion: SearchSuggestion) {
        searchText = suggestion.title
        performSearch(with: suggestion.completion)
        showSearchOverlay = false
    }
    
    func centerMapOnUserLocation() {
        guard let authViewModel = authViewModel else { return }
        locationManager.requestAuthorization()
        guard let location = locationManager.lastLocation else {
            isAwaitingLocation = true
            return
        }
        isAwaitingLocation = false
        hasCenteredOnUser = true
        authViewModel.cameraPosition = .region(
            MKCoordinateRegion(
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.0082, longitudeDelta: 0.0082)
            )
        )
        
        print("[CAMERA POSITION]: \(authViewModel.cameraPosition.region?.center.latitude ?? 0), \(authViewModel.cameraPosition.region?.center.longitude ?? 0)")
        
        Task {
            await loadReportsWith(location.coordinate)
        }
    }
    
    func handleMapMovement(center: CLLocationCoordinate2D) {
        guard let authViewModel = authViewModel else { return }
        let location = CLLocation(latitude: center.latitude, longitude: center.longitude)
       
        Task {
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled else { return }
            
            print(authViewModel.cameraPosition.region?.span.latitudeDelta ?? "")
            
            guard let request = MKReverseGeocodingRequest(location: location) else { return }
            let mapItems = try? await request.mapItems
            guard let mapItem = mapItems?.first else { return }
            
            let country = mapItem.addressRepresentations?.region?.identifier
            ?? mapItem.addressRepresentations?.regionName
            ?? "-1"
            
            let cityName = mapItem.addressRepresentations?.cityName ?? "-1"
            
            print(country)
            print(cityName)
            
        }
    }
}

@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    let manager = CLLocationManager()
    var lastLocation: CLLocation?
    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        authorizationStatus = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }
    
    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
        case .denied, .restricted:
            manager.stopUpdatingLocation()
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
    }
}
