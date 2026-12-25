//
//  ReportSpotsTests.swift
//  Community Issue ReporterTests
//

import CoreLocation
import Foundation
import MapKit
import Testing
@testable import Reportamelo

@MainActor
struct ReportSpotsTests {
    private struct Offline: Error {}

    /// Records the requests and answers with the given spots.
    private final class Backend {
        var spots: [ReportSpot]
        var fails = false
        /// The responses wait until it finishes.
        var gate: AsyncStream<Void>?
        var requests: [SpotsArea] = []

        init(_ spots: [ReportSpot] = []) { self.spots = spots }

        func load(_ area: SpotsArea) async throws -> [ReportSpot] {
            requests.append(area)
            if fails { throw Offline() }
            let response = spots
            _ = await gate?.first { _ in true }
            return response
        }
    }

    private let span = MKCoordinateSpan(latitudeDelta: 0.002, longitudeDelta: 0.002)
    private let place = CLLocationCoordinate2D(latitude: 13.7264, longitude: -89.1807)
    /// 0.0001 degrees of latitude are about 11 meters
    private let next = ReportSpot(id: "next", lat: 13.7265, lng: -89.1807)
    private let far = ReportSpot(id: "far", lat: 13.7284, lng: -89.1807)

    private func move(
        _ controller: ReportSpotsController,
        to place: CLLocationCoordinate2D,
        modifying reportId: String? = nil
    ) async throws {
        controller.mapDidMove(to: place, span: span, modifying: reportId)
        try await Task.sleep(for: .milliseconds(50))
    }

    @Test func warnsOnlyWhenThePickedPlaceIsReported() async throws {
        let backend = Backend([next, far])
        let controller = ReportSpotsController(loadSpots: backend.load)

        try await move(controller, to: place)
        #expect(controller.spots == [next, far])
        #expect(controller.spotInPlace == next)
        #expect(controller.isTipVisible)

        try await move(controller, to: .init(latitude: 13.7274, longitude: -89.1807))
        #expect(controller.spotInPlace == nil)
        #expect(!controller.isTipVisible)
    }

    @Test func aClosedTipComesBackWithTheNextSpot() async throws {
        let controller = ReportSpotsController(loadSpots: Backend([next, far]).load)
        try await move(controller, to: place)
        controller.dismissTip()

        try await move(controller, to: .init(latitude: 13.72645, longitude: -89.1807))
        #expect(controller.spotInPlace == next)
        #expect(!controller.isTipVisible)

        try await move(controller, to: far.coordinate.locationCoordinate)
        #expect(controller.spotInPlace == far)
        #expect(controller.isTipVisible)
    }

    @Test func ignoresTheSpotOfTheReportBeingModified() async throws {
        let controller = ReportSpotsController(loadSpots: Backend([next, far]).load)
        try await move(controller, to: place, modifying: "next")
        #expect(controller.spots == [far])
        #expect(controller.spotInPlace == nil)
    }

    @Test func requestsAgainOnlyOutsideTheLoadedArea() async throws {
        let backend = Backend([next])
        let controller = ReportSpotsController(loadSpots: backend.load)
        try await move(controller, to: place)
        try await move(controller, to: .init(latitude: 13.7274, longitude: -89.1807))
        #expect(backend.requests.count == 1)

        try await move(controller, to: .init(latitude: 13.7364, longitude: -89.1807))
        #expect(backend.requests.count == 2)
    }

    @Test func keepsTheSpotsWhenARequestFails() async throws {
        let backend = Backend([next])
        let controller = ReportSpotsController(loadSpots: backend.load)
        try await move(controller, to: place)

        backend.fails = true
        try await move(controller, to: .init(latitude: 13.7364, longitude: -89.1807))
        #expect(controller.spots == [next])

        /// The area wasn't loaded, so it is requested again
        try await move(controller, to: .init(latitude: 13.7364, longitude: -89.1807))
        #expect(backend.requests.count == 3)
    }

    @Test func ignoresALateResponseAfterComingBack() async throws {
        let backend = Backend([next, far])
        let controller = ReportSpotsController(loadSpots: backend.load)
        try await move(controller, to: place)

        let (gate, opener) = AsyncStream<Void>.makeStream()
        backend.gate = gate
        backend.spots = [ReportSpot(id: "other", lat: 13.7364, lng: -89.1807)]
        try await move(controller, to: .init(latitude: 13.7364, longitude: -89.1807))
        #expect(backend.requests.count == 2)
        #expect(controller.spots == [next, far])

        /// Back in the loaded area before the response arrives
        try await move(controller, to: place)
        opener.finish()
        try await Task.sleep(for: .milliseconds(50))
        #expect(controller.spots == [next, far])
        #expect(controller.spotInPlace == next)
    }
  
    @Test func tellsTheReportThatIsAlreadyInAPlace() async {
        let backend = Backend([next, far])
        let controller = ReportSpotsController(loadSpots: backend.load)
        let here = Coordinate(lat: place.latitude, lng: place.longitude)

        let near = await controller.reportedSpot(at: here)
        #expect(near == next)

        /// About 100 meters away
        let away = await controller.reportedSpot(at: .init(lat: 13.7274, lng: -89.1807))
        #expect(away == nil)

        backend.fails = true
        let offline = await controller.reportedSpot(at: here)
        #expect(offline == nil)
    }

    @Test func theRadiusStaysInTheLimitsOfTheEndpoint() {
        let center = Coordinate(lat: 13.7264, lng: -89.1807)
        let near = SpotsArea(center: center, span: .init(latitudeDelta: 0.0001, longitudeDelta: 0.0001))
        let country = SpotsArea(center: center, span: .init(latitudeDelta: 2, longitudeDelta: 2))
        #expect(near.radius == 100)
        #expect(near.widened.radius == 500)
        #expect(country.radius == 3_000)
        #expect(country.widened.radius == 3_000)
    }

    @Test func decodesTheResponse() throws {
        let json = #"[{"id":"SV-SSC-20261124-26ApigD0YjTEwGQS","lat":13.7264,"lng":-89.1807}]"#
        let spots = try JSONDecoder().decode([ReportSpot].self, from: Data(json.utf8))
        #expect(spots == [ReportSpot(id: "SV-SSC-20261124-26ApigD0YjTEwGQS", lat: 13.7264, lng: -89.1807)])
    }
}
