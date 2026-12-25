//
//  ReportSpotsController.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 22/12/26.
//

import CoreLocation
import MapKit
import Observation

/// Keeps the places already reported around the map where a citizen picks the location of
/// a report, and tells when the picked place is one of them.
@Observable
@MainActor
final class ReportSpotsController {
    typealias SpotsLoader = (SpotsArea) async throws -> [ReportSpot]

    /// Up to this distance, in meters, two reports are considered to be in the same place.
    static let samePlaceDistance: CLLocationDistance = 30

    private(set) var spots: [ReportSpot] = []
    /// The spot that is already in the picked place.
    private(set) var spotInPlace: ReportSpot?
    private(set) var isTipVisible = false

    @ObservationIgnored private let loadSpots: SpotsLoader
    @ObservationIgnored private var loadedArea: SpotsArea?
    @ObservationIgnored private var pickedPlace: Coordinate?
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    init(loadSpots: @escaping SpotsLoader = { try await MapExplorerRepository.shared.spots(in: $0) }) {
        self.loadSpots = loadSpots
    }

    /// Call it when the map stops moving.
    /// - Parameter reportId: the report being modified, whose own spot is left out.
    func mapDidMove(to center: CLLocationCoordinate2D, span: MKCoordinateSpan, modifying reportId: String? = nil) {
        let place = Coordinate(lat: center.latitude, lng: center.longitude)
        pickedPlace = place
        checkPickedPlace()

        /// Also when the area is already loaded: a late response would replace its spots.
        loadTask?.cancel()

        let visibleArea = SpotsArea(center: place, span: span)
        if let loadedArea, loadedArea.contains(visibleArea) { return }

        loadTask = Task {
            let area = visibleArea.widened
            do {
                let found = try await loadSpots(area)
                guard !Task.isCancelled else { return }
                spots = found.filter { $0.id != reportId }
                loadedArea = area
                checkPickedPlace()
            } catch {
                /// The spots are only a hint: a report can be created without them.
                #if DEBUG
                print("[SPOTS] failed to load the spots: \(error)")
                #endif
            }
        }
    }

    func dismissTip() {
        isTipVisible = false
    }

    /// The report that is already in a place, for when there is no map moving under it.
    func reportedSpot(at place: Coordinate) async -> ReportSpot? {
        do {
            let area = SpotsArea(center: place, radius: Self.samePlaceDistance)
            return nearestSpot(to: place, among: try await loadSpots(area))
        } catch {
            /// The spots are only a hint: a report can be created without them.
            #if DEBUG
            print("[SPOTS] failed to load the spots: \(error)")
            #endif
            return nil
        }
    }

    private func checkPickedPlace() {
        guard let pickedPlace else { return }

        let nearest = nearestSpot(to: pickedPlace, among: spots)

        /// A tip closed by the user stays closed until another spot is picked.
        guard nearest?.id != spotInPlace?.id else { return }
        spotInPlace = nearest
        isTipVisible = nearest != nil
    }

    private func nearestSpot(to place: Coordinate, among spots: [ReportSpot]) -> ReportSpot? {
        spots
            .map { (spot: $0, distance: distance(initial: place, final: $0.coordinate)) }
            .filter { $0.distance <= Self.samePlaceDistance }
            .min { $0.distance < $1.distance }?
            .spot
    }
}
