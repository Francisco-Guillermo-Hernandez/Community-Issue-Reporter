//
//  RecentReportsTests.swift
//  Community Issue ReporterTests
//

import Foundation
import Testing
@testable import Reportamelo

@MainActor
struct RecentReportsTests {
    private let place = Coordinate(lat: 13.7264, lng: -89.1807)

    private func report(at coordinate: Coordinate, title: String = "Pothole", creationMode: CreationMode? = .express) -> Report {
        Report(
            coordinate: coordinate,
            address: "Calle Principal",
            title: title,
            description: "A pothole was reported at this location.",
            severityId: 1,
            statusId: 1,
            issueTypeId: 1,
            matterToSolveId: 1,
            cellIndex: "",
            creationMode: creationMode
        )
    }

    private func mapReport(_ id: String, title: String = "Pothole") -> MapExplorerReport {
        MapExplorerReport(report(at: place, title: title), id: id, cityId: "city")
    }

    @Test func theReportBeingSentIsReplacedByTheSentOne() {
        let map = MapExplorerController()
        map.reports = [mapReport("old")]

        map.showRecent(mapReport("provisional"))
        #expect(map.visibleReports.map(\.id) == ["old", "provisional"])
        #expect(map.hasRecentReport(at: place))

        map.showRecent(mapReport("SV-1"), replacing: "provisional")
        #expect(map.visibleReports.map(\.id) == ["old", "SV-1"])
    }

    @Test func aReportThatCouldNotBeSentLeavesTheMap() {
        let map = MapExplorerController()
        map.showRecent(mapReport("provisional"))
        map.removeRecent("provisional")
        #expect(map.visibleReports.isEmpty)
        #expect(!map.hasRecentReport(at: place))
    }

    @Test func aRecentReportStaysUntilTheBackendListsIt() {
        let map = MapExplorerController()
        map.showRecent(mapReport("SV-1"))

        /// Another load of the map that still doesn't have it
        map.reports = [mapReport("old")]
        #expect(map.visibleReports.map(\.id) == ["old", "SV-1"])

        map.reports = [mapReport("SV-1", title: "From the backend"), mapReport("old")]
        #expect(map.visibleReports.map(\.title) == ["From the backend", "Pothole"])

        /// From here on the filters of the backend apply to it
        map.reports = []
        #expect(map.visibleReports.isEmpty)
    }

    @Test func onlyRecentReportsAreUpdated() {
        let map = MapExplorerController()
        map.updateRecent(mapReport("SV-1"))
        #expect(map.visibleReports.isEmpty)

        map.showRecent(mapReport("SV-1"))
        map.updateRecent(mapReport("SV-1", title: "Big pothole"))
        #expect(map.visibleReports.map(\.title) == ["Big pothole"])
    }

    @Test func theCreationModeIsSentOnlyWhenThereIsOne() throws {
        func body(_ mode: CreationMode?) throws -> [String: Any] {
            let data = try JSONEncoder().encode(report(at: place, creationMode: mode).toDao())
            return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        }
        #expect(try body(.express)["creationMode"] as? String == "express")
        #expect(try body(.full)["creationMode"] as? String == "full")
        #expect(try body(nil)["creationMode"] == nil)
        #expect(report(at: place).toDao().toModel().creationMode == .express)
    }

    @Test func theFormCanOpenOnThePhotos() {
        let controller = ReportController()
        controller.reset(to: .media)
        controller.configureSteps(for: .all)
        #expect(controller.currentStep == .media)

        controller.reset()
        #expect(controller.currentStep == .location)
    }

    @Test func aKnownPlaceSkipsTheLocationStep() {
        let picked = Locator(countryCode: "SV", cityId: "city", groupingNameCode: "SSC", address: "Calle Principal")
        let model = ReportDataModel()
        model.isLoadingAddress = true
        model.setPlace(place, locator: picked)

        #expect(model.report.coordinate == place)
        #expect(model.report.address == "Calle Principal")
        #expect(model.locator.cityId == "city")
        #expect(model.locator.groupingNameCode == "SSC")
        #expect(model.isDifferentLocation)
        #expect(!model.isLoadingAddress)

        /// The map of the location step clears the city while it moves: the popup keeps its own
        model.locator.cityId = ""
        #expect(picked.cityId == "city")
    }

    @Test func anUnknownPlaceIsLeftToTheMapOfTheForm() {
        let model = ReportDataModel()
        model.setPlace(place, locator: nil)
        #expect(model.report.coordinate == place)
        #expect(model.locator.cityId.isEmpty)
        #expect(model.isDifferentLocation)
    }
}
