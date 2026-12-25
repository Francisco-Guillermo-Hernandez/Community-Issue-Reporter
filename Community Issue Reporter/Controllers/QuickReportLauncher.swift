//
//  QuickReportLauncher.swift
//  Community Issue Reporter
//

import Foundation
import Observation

/// Checks a long press on the map before the quick report popup is opened: the popup is
/// not shown outside the supported countries, nor past the monthly report limit.
@Observable
@MainActor
final class QuickReportLauncher {
    /// The pressed place, marked on the map until the flow ends.
    private(set) var pressedSpot: QuickReportSpot?
    private(set) var isChecking = false
    /// The popup to present.
    var presented: QuickReport?
    var showOutOfBounds = false
    var showReportLimit = false

    /// Applies the same monthly limits as the "Add" tab.
    private let limits = CreateReportController()
    private let spots = ReportSpotsController()
    /// The popup that waits for the answer to the report limit.
    @ObservationIgnored private var waiting: QuickReport?
    @ObservationIgnored private var isLimitLifted = false

    func longPress(at coordinate: Coordinate) {
        guard !isChecking, presented == nil, !showReportLimit else { return }
        isChecking = true
        pressedSpot = QuickReportSpot(coordinate: coordinate)
        Task { await check(coordinate) }
    }

    func answerLimit(_ interaction: InteractionType) {
        isLimitLifted = interaction != .noThanks
        limits.handleUserAction(interaction)
        showReportLimit = false
    }

    /// Call it when the report limit sheet is gone.
    func limitDismissed() {
        if isLimitLifted {
            presented = waiting
        } else {
            pressedSpot = nil
        }
        waiting = nil
        isLimitLifted = false
    }

    /// Call it when the popup is gone.
    func popupDismissed() {
        pressedSpot = nil
    }

    private func check(_ coordinate: Coordinate) async {
        defer { isChecking = false }

        /// The three requests run at the same time
        let lookUp = Task { await QuickReportController.lookUpPlace(coordinate) }
        let count = Task { await limits.getReportsCount() }
        let existing = Task { await spots.reportedSpot(at: coordinate) }

        let place = await lookUp.value
        if case .notSupported = place {
            pressedSpot = nil
            showOutOfBounds = true
            return
        }

        await count.value
        let spot = await existing.value
        let report = QuickReport(coordinate: coordinate, place: place, isNearReport: spot != nil)

        if limits.showReportsLimitSheet {
            waiting = report
            showReportLimit = true
        } else {
            presented = report
        }
    }
}
