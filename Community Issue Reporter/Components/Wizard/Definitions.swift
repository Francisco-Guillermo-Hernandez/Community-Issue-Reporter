//
//  Definitions.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 15/6/26.
//

import Foundation
import SwiftUI

enum ReportStep: Int, CaseIterable, Comparable {
    case location = 1
    case media = 2
    case details = 3
    case facts = 4
    case confirmation = 5
    
    /// Steps of the wizard for a kind of issue: "Facts" only applies to contraventions.
    static func flow(for issueType: IssueTypes) -> [ReportStep] {
        issueType == .contraventions ? allCases : allCases.filter { $0 != .facts }
    }
    
    static func < (lhs: ReportStep, rhs: ReportStep) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
    
    var metadataKey: String {
        switch self {
            case .location: return "Location"
            case .media: return "Attachments"
            case .details: return "Details"
            case .confirmation: return "Confirmation"
            case .facts: return "Facts"
        }
    }
    
    var color: Color {
        switch self {
            case .location: return Color.theme.primary
            case .media: return Color.theme.primary
            case .details: return Color.theme.primary
            case .confirmation: return Color.theme.secondary
            case .facts: return Color.primary
        }
    }
}

struct StepsMetadata: Identifiable {
    var id: String = UUID().uuidString
    var title: String
    var description: String
    var icon: String
}

let facts = StepsMetadata(
    title: String(localized: "Facts"),
    description: String(localized: "Explain in great detail"),
    icon: "bubble.and.pencil"
)

let stepsMetadata: [String: StepsMetadata] = [
    "Facts": facts,
    "Location": StepsMetadata(
        title: String(localized: "Location"),
        description: String(localized: "Where did it happen?"),
        icon: "location.magnifyingglass"
    ),
    "Attachments": StepsMetadata(
        title: String(localized: "Attachments"),
        description: String(localized: "Add photos or videos"),
        icon: "photo.badge.plus"
    ),
    "Details": StepsMetadata(
        title: String(localized: "Details"),
        description: String(localized: "What happened?"),
        icon: "long.text.page.and.pencil"
    ),
    "Confirmation": StepsMetadata(
        title: String(localized: "Confirmation"),
        description: String(localized: "We received your report. Thanks!"),
        icon: "text.badge.checkmark"
    ),
]
