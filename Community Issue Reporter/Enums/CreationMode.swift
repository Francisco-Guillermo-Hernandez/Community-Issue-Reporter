//
//  CreationMode.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 24/12/26.
//

import Foundation

enum CreationMode: String, CaseIterable, Codable, Equatable {
    case express
    case full
    
    var description: String {
        switch self {
        case .express:
            return String(localized: "Express")
        case .full:
            return String(localized: "Full")
        }
    }
}
