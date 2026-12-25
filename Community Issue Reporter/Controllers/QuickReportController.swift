//
//  QuickReportController.swift
//  Community Issue Reporter
//

import CoreLocation
import FirebaseCrashlytics
import Foundation
import MapKit
import Observation

/// Resolves the place picked on the map and sends a report about it, without pictures.
@Observable
@MainActor
final class QuickReportController {
    enum Place {
        case resolving
        case found(Locator, name: String)
        case notSupported
        case failed
    }

    enum Phase {
        case choosing
        case sending
        case submitted
    }

    let coordinate: Coordinate
    private(set) var place: Place = .resolving
    private(set) var phase: Phase = .choosing
    /// The report that was sent.
    private(set) var submittedOption: QuickReportOption?
    /// Code of the report that was sent.
    private(set) var reportId = ""
    /// Path of the link to share it. Empty when the link couldn't be created.
    private(set) var shareLink = ""
    /// The report that was sent, to modify it.
    @ObservationIgnored private var submittedReport: Report?
    var presentError = false

    init(coordinate: Coordinate, place: Place = .resolving) {
        self.coordinate = coordinate
        self.place = place
    }

    var locator: Locator? {
        if case .found(let locator, _) = place { return locator }
        return nil
    }

    var placeName: String? {
        if case .found(_, let name) = place { return name }
        return nil
    }

    func resolvePlace() async {
        place = .resolving
        place = await Self.lookUpPlace(coordinate)
    }

    static func lookUpPlace(_ coordinate: Coordinate) async -> Place {
        guard let request = MKReverseGeocodingRequest(location: coordinate.location),
              let mapItem = try? await request.mapItems.first else {
            return .failed
        }

        let countryCode = mapItem.addressRepresentations?.region?.identifier ?? "SV"
        guard isAllowedCountry(countryCode) else {
            return .notSupported
        }

        var cityName = mapItem.addressRepresentations?.cityName ?? "San Salvador"

        /// Same fixes as the map pickers: these names are wrong in Apple Maps
        if cityName == "Sesuntepeque" { cityName = "Sensuntepeque" }
        if cityName == "Unión" || cityName == "Union" { cityName = "La Unión" }

        var locator = LocatorDAO.shared.findBy(countryCode: countryCode, cityName: cityName)
        if locator.cityId.isEmpty {
            locator = LocatorDAO.shared.findByNearest(countryCode: countryCode, lat: coordinate.lat, lng: coordinate.lng)
        }
        guard !locator.cityId.isEmpty else {
            return .notSupported
        }

        let address = mapItem.address?.fullAddress ?? mapItem.address?.shortAddress ?? "Unknown"
        locator.address = String(address.prefix(addressMaxCharacters))
        return .found(locator, name: mapItem.address?.shortAddress ?? address)
    }

    func submit(_ option: QuickReportOption) async {
        guard phase == .choosing,
              let locator,
              let matter = mattersToResolve.first(where: { $0.id == option.matterId }) else { return }
        phase = .sending

        /// Its own model: a report being written in the wizard is not touched.
        let model = ReportDataModel()
        model.setMatterToSolve(matter)
        model.updateCoordinate(coordinate)
        model.updateLocator(with: locator)
        model.report.title = option.title
        model.report.description = option.reportDescription
        model.report.creationMode = .express

        /// On the map from now on, so nobody reports the same place while this is sent
        let map = MapExplorerController.shared
        let provisionalId = UUID().uuidString
        map.showRecent(MapExplorerReport(model.report, id: provisionalId, cityId: locator.cityId))

        let reportController = ReportController()
        await reportController.startRePorting(model)

        do {
            /// Throws if /reports/start failed, as there is no session.
            try await reportController.createReport(using: model)
        } catch {
            Crashlytics.crashlytics().record(error: error)
            map.removeRecent(provisionalId)
            phase = .choosing
            presentError = true
            return
        }

        /// The report already exists: a failure from here on must not ask to send it again.
        do {
            try await reportController.createShareableLink(model)
        } catch {
            Crashlytics.crashlytics().record(error: error)
        }

        map.showRecent(
            MapExplorerReport(
                model.report,
                id: reportController.reportId,
                cityId: locator.cityId,
                shareUrl: reportController.shareableLink
            ),
            replacing: provisionalId
        )

        if !UserRepository.shared.isGuestUser() {
            do {
                try await CounterRepository.shared.increase()
            } catch {
                Crashlytics.crashlytics().record(error: error)
            }
        }

        SettingsStore.shared.reportsCount += 1
        SettingsStore.shared.lastReportDate = Date()

        reportId = reportController.reportId
        shareLink = reportController.shareableLink
        model.report.cityId = locator.cityId
        model.report.shareUrl = shareLink
        submittedReport = model.report
        submittedOption = option
        phase = .submitted
    }

    /// A copy of the report that was sent: leaving the form without saving must not change it.
    func reportToModify() -> Report? {
        submittedReport?.toDao().toModel()
    }
}
