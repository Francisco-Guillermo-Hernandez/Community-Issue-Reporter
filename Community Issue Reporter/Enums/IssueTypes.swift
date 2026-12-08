//
//  IssueTypes.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 21/2/26.
//

import SwiftUI

enum IssueTypes: String, CaseIterable, Identifiable, Codable {
    case all = "asterisk.circle"
    case road = "road.lanes"
    case publicSpace = "tree"
    case building = "building.2"
    case publicService = "water.waves"
    case healthAndSanitization = "heart.text.clipboard"
    case environment = "cloud.sun.rain.fill"
    case security = "person.2.shield"
    case education = "pencil.line"
    case urbanDevelopment = "figure.and.child.holdinghands"
    case contraventions =  "person.line.dotted.person.fill"
    case other = "ellipsis"
    
    var id: String { self.rawValue }
    var title: String {
        switch self {
        case .all:
            return String(localized: "All")
        case .road:
            return String(localized: "Road")
        case .publicSpace:
            return String(localized: "Public Space")
        case .building:
            return String(localized: "Building")
        case .education:
            return String(localized: "Education")
        case .urbanDevelopment:
            return String(localized: "Desarrollo urbano")
        case .healthAndSanitization:
            return String(localized: "Health and Sanitation")
        case .security:
            return String(localized: "Security")
        case .publicService:
            return String(localized: "Public Service")
        case .environment:
            return String(localized: "Environment")
        case .contraventions:
            return String(localized: "Contraventions")
        case .other:
            return String(localized: "Other")
        }
    }
    
    var identifier: Int {
        switch self {
        case .all:
            return 0
        case .road:
            return 1
        case .publicSpace:
            return 2
        case .building:
            return 3
        case .publicService:
            return 4
        case .healthAndSanitization:
            return 5
        case .environment:
            return 6
        case .security:
            return 7
        case .education:
            return 8
        case .urbanDevelopment:
            return 9
        case .contraventions:
            return 10
        case .other:
            return 11

        }
    }
    
    var color: Color {
        switch self {
        case .road:
            return .red
        case .publicSpace:
            return .red
        case .building:
            return .red
        case .other:
            return .red
        default:
            return .primary
        }
    }

    var iconName: String { self.rawValue }
}
