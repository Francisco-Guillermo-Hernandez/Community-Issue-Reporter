//
//  QuickReportOption.swift
//  Community Issue Reporter
//

import SwiftUI

/// The problems that can be reported with a long press on the map.
enum QuickReportOption: String, CaseIterable, Identifiable {
    case pothole
    case fallenTree
    case streetLight

    var id: String { rawValue }

    /// Matter of `mattersToResolve` the report is filed under.
    var matterId: Int {
        switch self {
        case .pothole: return 1
        case .fallenTree: return 6
        case .streetLight: return 5
        }
    }

    /// Also the title of the report, so it has to pass `titleValidator`.
    var title: String {
        switch self {
        case .pothole: return String(localized: "Pothole")
        case .fallenTree: return String(localized: "Fallen tree")
        case .streetLight: return String(localized: "Burned out light")
        }
    }

    var reportDescription: String {
        switch self {
        case .pothole: return String(localized: "A pothole was reported at this location.")
        case .fallenTree: return String(localized: "A fallen tree was reported at this location.")
        case .streetLight: return String(localized: "A burned out street light was reported at this location.")
        }
    }

    var imageName: String {
        switch self {
        case .pothole: return "QuickPothole"
        case .fallenTree: return "QuickFallenTree"
        case .streetLight: return "QuickStreetLight"
        }
    }
}

/// A place picked on the map with a long press.
struct QuickReportSpot: Identifiable {
    let id = UUID()
    let coordinate: Coordinate
}

/// What the popup is opened with, once the long press was checked.
struct QuickReport: Identifiable {
    let id = UUID()
    let coordinate: Coordinate
    let place: QuickReportController.Place
    /// There is already a report close to the pressed place.
    let isNearReport: Bool
}

extension EnvironmentValues {
    /// The location of the report was already picked, so its map must not jump to the user.
    @Entry var isReportLocationPreset: Bool = false
}
