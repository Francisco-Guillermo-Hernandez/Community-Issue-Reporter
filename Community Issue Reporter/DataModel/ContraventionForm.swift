//
//  ContraventionForm.swift
//  Community Issue Reporter
//
//  Editable state of the "Facts" step for contraventions (coexistence issues
//  between neighbors). The form keeps plain strings for the inputs, validates
//  them with the validators in CreateRequestValidator.swift and builds the
//  `Contravention` that travels with the report.
//

import Foundation
import Observation

// MARK: - Party (complainant / offender)

@Observable
final class PartyForm {
    let role: ActorRole
    var actorId: UUID = UUID()
    var entityKind: EntityKind = .individual
    var isUnknown: Bool = false
    var firstName: String = ""
    var lastName: String = ""
    var businessName: String = ""
    var documentType: DocumentType = .dui
    var documentNumber: String = ""
    var phoneNumber: String = ""
    var email: String = ""

    init(role: ActorRole) {
        self.role = role
    }

    var hasDocument: Bool { !documentNumber.trimmed.isEmpty }
    var hasContact: Bool { !phoneNumber.trimmed.isEmpty || !email.trimmed.isEmpty }

    var isDocumentValid: Bool {
        passes(documentNumberValidator(for: documentType), documentNumber)
    }

    var isContactValid: Bool {
        passes(optionalValidators(phoneValidator), phoneNumber)
            && passes(optionalValidators(emailValidator), email)
    }

    /// The complainant must be identified (names + document) and reachable
    /// (phone or email) so the municipality can follow up the case.
    var isValidAsComplainant: Bool {
        passes(personNameValidator, firstName)
            && passes(personNameValidator, lastName)
            && isDocumentValid
            && hasContact
            && isContactValid
    }

    /// Usually only partial data of the offender is known: it can be unknown,
    /// otherwise a name is enough and the rest is optional (but must be valid).
    var isValidAsOffender: Bool {
        if isUnknown { return true }

        let isNameValid: Bool
        switch entityKind {
            case .business:
                isNameValid = passes(businessNameValidator, businessName)
            case .individual:
                isNameValid = passes(personNameValidator, firstName)
                    && passes(optionalValidators(personNameValidator), lastName)
        }

        return isNameValid && (!hasDocument || isDocumentValid) && isContactValid
    }

    func toActor() -> Actor {
        if isUnknown {
            return Actor(id: actorId, role: role, entityKind: entityKind, isUnknown: true)
        }

        let isBusiness = entityKind == .business
        let document = hasDocument
            ? IdentityDocument(type: documentType, number: documentNumber.trimmed)
            : nil
        let contact = hasContact
            ? ContactInfo(phoneNumber: phoneNumber.trimmed.nilIfEmpty, email: email.trimmed.nilIfEmpty)
            : nil

        return Actor(
            id: actorId,
            role: role,
            entityKind: entityKind,
            firstName: isBusiness ? nil : firstName.trimmed.nilIfEmpty,
            lastName: isBusiness ? nil : lastName.trimmed.nilIfEmpty,
            businessName: isBusiness ? businessName.trimmed.nilIfEmpty : nil,
            document: document,
            contact: contact,
            isUnknown: false
        )
    }

    func load(from actor: Actor) {
        actorId = actor.id
        entityKind = actor.entityKind
        isUnknown = actor.isUnknown
        firstName = actor.firstName ?? ""
        lastName = actor.lastName ?? ""
        businessName = actor.businessName ?? ""
        documentType = actor.document?.type ?? .dui
        documentNumber = actor.document?.number ?? ""
        phoneNumber = actor.contact?.phoneNumber ?? ""
        email = actor.contact?.email ?? ""
    }
}

// MARK: - Contravention

@Observable
final class ContraventionForm {
    var facts: String = ""
    var occurredAt: Date = Date()
    var isRecurring: Bool = false
    var recurrenceNotes: String = ""
    var isAnonymous: Bool = false
    var complainant = PartyForm(role: .complainant)
    var offender = PartyForm(role: .offender)

    /// Server-managed data (routing, status history, signature, creation date)
    /// kept as-is when modifying an existing report.
    private var existing: Contravention?

    var isFactsValid: Bool {
        passes(factsValidator, facts)
    }

    var isTimingValid: Bool {
        occurredAt <= Date() && passes(recurrenceNotesValidator, recurrenceNotes)
    }

    /// Gate of the "Facts" step.
    var isValid: Bool {
        isFactsValid
            && isTimingValid
            && (isAnonymous || complainant.isValidAsComplainant)
            && offender.isValidAsOffender
    }

    func reset() {
        facts = ""
        occurredAt = Date()
        isRecurring = false
        recurrenceNotes = ""
        isAnonymous = false
        complainant = PartyForm(role: .complainant)
        offender = PartyForm(role: .offender)
        existing = nil
    }

    func load(from contravention: Contravention) {
        reset()
        existing = contravention
        facts = contravention.facts
        occurredAt = contravention.timing.occurredAt ?? Date()
        isRecurring = contravention.timing.isRecurring
        recurrenceNotes = contravention.timing.recurrenceNotes ?? ""
        isAnonymous = contravention.isAnonymous

        if let actor = contravention.complainants.first {
            complainant.load(from: actor)
        }
        if let actor = contravention.offenders.first {
            offender.load(from: actor)
        }
    }

    /// Builds the contravention to send. The backend validates it again and
    /// owns the routing status, status history and creation date.
    func build(using locator: Locator) -> Contravention {
        let jurisdiction = Jurisdiction(
            countryCode: locator.countryCode,
            department: locator.secondLevel,
            municipality: locator.groupingName,
            district: locator.thirdLevel.nilIfEmpty,
            authorityId: locator.groupingId,
            delegationName: nil
        )

        let routing = existing?.routing ?? RoutingInfo(
            jurisdiction: jurisdiction,
            channel: .manual,
            status: .pending,
            dispatchedAt: nil,
            officialReferenceNumber: nil,
            templateId: nil,
            templateVersion: nil
        )

        return Contravention(
            facts: facts.trimmed,
            complainants: isAnonymous ? [] : [complainant.toActor()],
            offenders: [offender.toActor()],
            isAnonymous: isAnonymous,
            timing: IncidentTiming(
                occurredAt: occurredAt,
                isRecurring: isRecurring,
                recurrenceNotes: isRecurring ? recurrenceNotes.trimmed.nilIfEmpty : nil
            ),
            routing: routing,
            signature: existing?.signature,
            statusHistory: existing?.statusHistory ?? [],
            createdAt: existing?.createdAt ?? Date(),
            updatedAt: existing == nil ? nil : Date()
        )
    }
}

// MARK: - Helpers

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
