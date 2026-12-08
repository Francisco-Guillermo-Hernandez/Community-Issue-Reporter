//
//  Contravention.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 18/11/26.
//

import Foundation

///
enum EntityKind: String, Codable, Sendable {
    case individual
    case business
}

///
enum ActorRole: String, Codable, Sendable {
    case complainant
    case offender
    case witness // Útil si luego permiten agregar testigos
}

///
struct IdentityDocument: Codable, Hashable, Sendable {
    var type: DocumentType
    var number: String
}

///
struct ContactInfo: Codable, Hashable, Sendable {
    var phoneNumber: String?
    var email: String?
}

///
struct Actor: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var role: ActorRole
    var entityKind: EntityKind = .individual
    
    // Opcionales porque del contraventor muchas veces solo se conoce un dato parcial
    var firstName: String?
    var lastName: String?
    var businessName: String?
    
    var document: IdentityDocument?
    var contact: ContactInfo?
    var isUnknown: Bool = false
}

// MARK: - Jurisdicción y Enrutamiento

struct Jurisdiction: Codable, Hashable, Sendable {
    var countryCode: String // "SV"
    var department: String  // "San Salvador"
    var municipality: String // "San Salvador Centro"
    var district: String?   // "San Salvador" / "Mejicanos"
    var authorityId: String // ID interno de la alcaldía/delegación destino
    var delegationName: String? // "Delegación Contravencional"
}

enum DispatchChannel: String, Codable, Sendable {
    case api, email, pdfExport, manual
}

enum DispatchStatus: String, Codable, Sendable {
    case pending, sent, acknowledged, failed
}

struct RoutingInfo: Codable, Hashable, Sendable {
    var jurisdiction: Jurisdiction
    var channel: DispatchChannel
    var status: DispatchStatus
    @OptionalEpochMillis var dispatchedAt: Date?
    var officialReferenceNumber: String? // Referencia asignada por la alcaldía
    var templateId: String?              // Ej. "SV-SSC-DC-DENUNCIA"
    var templateVersion: String?         // Ej. "02"
}

///
struct DigitalSignature: Codable, Hashable, Sendable {
    var signerName: String
    var signatureImageURL: URL?
    @EpochMillis var signedAt: Date
}

///
struct IncidentTiming: Codable, Hashable, Sendable {
    @OptionalEpochMillis var occurredAt: Date?
    var isRecurring: Bool = false
    var recurrenceNotes: String?
}

///
struct StatusEvent: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    /// Numeric status (same catalog as `Report.statusId`). IssueStatus' raw values are
    /// SF Symbol names, so they can't be the wire format shared with the backend.
    var statusId: Int
    @EpochMillis var changedAt: Date
    var note: String?
    
    var status: IssueStatus {
        IssueStatus.allCases.first(where: { $0.identifier == statusId }) ?? .reported
    }
}

// MARK: - Modelo Principal

struct Contravention: Codable, Hashable, Sendable {
    var facts: String
    var complainants: [Actor]
    var offenders: [Actor]
    var isAnonymous: Bool = false
    var timing: IncidentTiming
    var routing: RoutingInfo
    var signature: DigitalSignature?
    var statusHistory: [StatusEvent] = []
    @EpochMillis var createdAt: Date
    @OptionalEpochMillis var updatedAt: Date?
}
