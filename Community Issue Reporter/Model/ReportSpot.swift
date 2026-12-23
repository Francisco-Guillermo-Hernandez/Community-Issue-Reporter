//
//  ReportSpot.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 22/12/26.
//

import CoreLocation
import MapKit

/// A place where something is already reported, without the details of the report.
struct ReportSpot: Codable, Identifiable, Equatable {
    let id: String
    let lat: Double
    let lng: Double

    var coordinate: Coordinate { Coordinate(lat: lat, lng: lng) }
}

/// The circle of the map whose spots are requested.
struct SpotsArea: Equatable {
    /// Limits of the endpoint, in meters. Out of them it answers with an empty list.
    static let allowedRadius: ClosedRange<CLLocationDistance> = 100...3_000

    let center: Coordinate
    let radius: CLLocationDistance

    init(center: Coordinate, radius: CLLocationDistance) {
        self.center = center
        self.radius = min(max(radius, Self.allowedRadius.lowerBound), Self.allowedRadius.upperBound)
    }

    /// The circle that covers what the map is showing, corners included.
    init(center: Coordinate, span: MKCoordinateSpan) {
        let metersPerDegree = 111_320.0
        let halfHeight = span.latitudeDelta / 2 * metersPerDegree
        let halfWidth = span.longitudeDelta / 2 * metersPerDegree * cos(center.lat * .pi / 180)
        self.init(center: center, radius: hypot(halfHeight, halfWidth))
    }

    /// A wider area, so that small movements of the map don't need another request.
    var widened: SpotsArea {
        SpotsArea(center: center, radius: max(radius * 2, 500))
    }

    func contains(_ other: SpotsArea) -> Bool {
        distance(initial: center, final: other.center) + other.radius <= radius
    }
}
