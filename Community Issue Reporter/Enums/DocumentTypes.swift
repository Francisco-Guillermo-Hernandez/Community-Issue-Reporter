//
//  DocumentTypes.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 18/11/26.
//

import Foundation

enum DocumentType: String, CaseIterable, Identifiable, Codable {
    
    ///
    case dui
    case dni
    
    var id: String { self.rawValue }
    
    var name: String {
        switch self {
            /// El Salvador
            case .dui: return String(localized: "DUI")
            case .dni: return String(localized: "DNI")
        }
    }
    
    var description: String {
        switch self {
            case .dui: return String(localized: "Documento único de identidad")
            
            case .dni: return String(localized: "Documento nacional de identificación")
        }
    }
    
    var regex: String {
        
        switch self {
            case .dui: return "^\\d{8}-\\d+$" /// 00016297-5
            case .dni: return ""
        }
    }
    
    /// Characters accepted while typing (used as the TextInput filter).
    var allowedCharacters: String {
        switch self {
            case .dui: return "[0-9-]"
            case .dni: return "[a-zA-Z0-9-]"
        }
    }
    
    /// Example shown as placeholder.
    var placeholder: String {
        switch self {
            case .dui: return "00000000-0"
            case .dni: return String(localized: "Document number")
        }
    }
    
    /// Checks the format (regex, when defined) and, for the DUI, its check digit.
    func isValid(_ number: String) -> Bool {
        let value = number.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return false }
        
        if !regex.isEmpty, value.range(of: regex, options: .regularExpression) == nil {
            return false
        }
        
        switch self {
            case .dui:
                return isValidSalvadoranDUI(value)
            case .dni:
                /// No official format defined yet: accept a reasonable length.
                return (5...20).contains(value.count)
        }
    }
}


///
func isValidSalvadoranDUI(_ dui: String) -> Bool {
    // Strip hyphens or spaces
    let digits = dui.filter { $0.isNumber }
    
    // A valid DUI must have exactly 9 digits
    guard digits.count == 9 else { return false }
    
    let numbers = digits.compactMap { Int(String($0)) }
    let checkDigit = numbers[8]
    
    // Multiply the first 8 digits by weights 9 down to 2
    var sum = 0
    for i in 0..<8 {
        sum += numbers[i] * (9 - i)
    }
    
    let remainder = sum % 10
    let calculatedCheckDigit = (remainder == 0) ? 0 : (10 - remainder)
    
    return checkDigit == calculatedCheckDigit
}
