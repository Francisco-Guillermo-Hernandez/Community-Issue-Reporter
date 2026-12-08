//
//  CreateRequestValidator.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 29/3/26.
//

import Foundation

/// 
let titleMinCharacters: Int = 5
let titleMaxCharacters: Int = 40
let titleValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "The title can't be empty"),
        fn: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "The title can't be longer than \(titleMaxCharacters) characters"),
        fn: { $0.count <= titleMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "The title can't be shorter than \(titleMinCharacters) characters"),
        /// Spaces alone don't count: "     " is not a valid title
        fn: { $0.trimmingCharacters(in: .whitespacesAndNewlines).count >= titleMinCharacters }
    )
]

///
let descriptionMinCharacters: Int = 5
let descriptionMaxCharacters: Int = 150
let descriptionValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "The description can't be empty"),
        fn: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "The description can't be longer than \(descriptionMaxCharacters) characters"),
        fn: { $0.count <= descriptionMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "The description can't be shorter than \(descriptionMinCharacters) characters"),
        /// Spaces alone don't count: "     " is not a valid description
        fn: { $0.trimmingCharacters(in: .whitespacesAndNewlines).count >= descriptionMinCharacters }
    )
]

///
let addressMinCharacters: Int = 5
let addressMaxCharacters: Int = 200
let addressValidator: [Validator] = [
    Validator(
        name: "Isn't too long",
        message: String(localized: "The address can't be longer than \(addressMaxCharacters) characters"),
        fn: { $0.count <= addressMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "The address can't be shorter than \(addressMinCharacters) characters"),
        fn: { $0.count >= addressMinCharacters }
    ),
]

let addressRegex = "[\\p{L}\\p{M}\\p{N}\\s,.#/°º'’\\-]"

/// Free text (title, description, facts...): letters (with accents and ñ), numbers,
/// whitespace and common punctuation, including the "smart" quotes and dashes
/// that the iOS keyboard inserts automatically (’ ‘ “ ” – —).
let freeTextRegex = "[\\p{L}\\p{M}\\p{N}\\s.,;:¿?¡!()\"'‘’“”«»#/%$&@+=*_°º…\\-–—]"

var emailValidator: [Validator] = [
    Validator(
        name: "Validate email",
        message: String(localized: "Your email is invalid"),
        fn: { value in
            let emailRegex = /^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}$/
            return value.wholeMatch(of: emailRegex) != nil
        }
        
    )
]

/// Validator to evaluate userName in ...
let userNameMinCharacters: Int = 3
let userNameMaxCharacters: Int = 20
let userNameValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "User name can't be empty"),
        fn: { !$0.isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "User name can't be longer than \(userNameMaxCharacters) characters"),
        fn: { $0.count <= userNameMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "User name can't be shorter than \(userNameMinCharacters) characters"),
        fn: { $0.count >= userNameMinCharacters }
    )
]

let userNameRegex = "[a-zA-Z0-9._-]"

let blockReasonMinCharacters: Int = 12
let blockReasonMaxCharacters: Int = 150
let blockReasonValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "The reason can't be empty"),
        fn: { !$0.isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "The reason can't be longer than \(blockReasonMaxCharacters) characters"),
        fn: { $0.count <= blockReasonMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "The reason can't be shorter than \(blockReasonMinCharacters) characters"),
        fn: { $0.count >= blockReasonMinCharacters }
    )
]

// MARK: - Contraventions

/// Facts of a contravention (coexistence issue between neighbors)
let factsMinCharacters: Int = 20
let factsMaxCharacters: Int = 1000
let factsValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "Please describe what happened"),
        fn: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "The facts can't be longer than \(factsMaxCharacters) characters"),
        fn: { $0.count <= factsMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "Please give more details, at least \(factsMinCharacters) characters"),
        fn: { $0.trimmingCharacters(in: .whitespacesAndNewlines).count >= factsMinCharacters }
    )
]

/// Free text allowed in the facts (letters, numbers and common punctuation)
let factsRegex = freeTextRegex

/// Optional notes when the issue happens repeatedly
let recurrenceNotesMaxCharacters: Int = 200
let recurrenceNotesValidator: [Validator] = [
    Validator(
        name: "Isn't too long",
        message: String(localized: "The notes can't be longer than \(recurrenceNotesMaxCharacters) characters"),
        fn: { $0.count <= recurrenceNotesMaxCharacters }
    )
]

/// First and last names of the people involved
let personNameMinCharacters: Int = 2
let personNameMaxCharacters: Int = 60
let personNameValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "This name can't be empty"),
        fn: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "This name can't be longer than \(personNameMaxCharacters) characters"),
        fn: { $0.count <= personNameMaxCharacters }
    ),
    Validator(
        name: "Isn't too short",
        message: String(localized: "This name can't be shorter than \(personNameMinCharacters) characters"),
        fn: { $0.trimmingCharacters(in: .whitespacesAndNewlines).count >= personNameMinCharacters }
    )
]

let personNameRegex = "[\\p{L}\\p{M}\\s.'’-]"

/// Name of a business (store, bar, workshop...)
let businessNameMaxCharacters: Int = 100
let businessNameValidator: [Validator] = [
    Validator(
        name: "Isn't empty",
        message: String(localized: "The business name can't be empty"),
        fn: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    ),
    Validator(
        name: "Isn't too long",
        message: String(localized: "The business name can't be longer than \(businessNameMaxCharacters) characters"),
        fn: { $0.count <= businessNameMaxCharacters }
    )
]

let businessNameRegex = "[\\p{L}\\p{M}\\p{N}\\s.,&'’-]"

/// Salvadoran phone numbers: 8 digits starting with 2 (landline), 6 or 7 (mobile)
let phoneValidator: [Validator] = [
    Validator(
        name: "Validate phone",
        message: String(localized: "Use an 8-digit phone number, e.g. 7000-0000"),
        fn: { $0.range(of: "^[267]\\d{3}-?\\d{4}$", options: .regularExpression) != nil }
    )
]

let phoneRegex = "[0-9-]"

/// Characters accepted while typing an email
let emailCharactersRegex = "[A-Za-z0-9._%+@-]"

/// Validators for the number of an identity document of the given type
func documentNumberValidator(for type: DocumentType) -> [Validator] {
    [
        Validator(
            name: "Isn't empty",
            message: String(localized: "The document number can't be empty"),
            fn: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        ),
        Validator(
            name: "Is a valid document",
            message: type == .dui
                ? String(localized: "This DUI isn't valid, check the number and the digit after the hyphen")
                : String(localized: "This document number isn't valid"),
            fn: { type.isValid($0) }
        )
    ]
}

/// Makes a list of validators accept an empty value (for optional fields)
func optionalValidators(_ validators: [Validator]) -> [Validator] {
    validators.map { validator in
        Validator(
            name: validator.name,
            message: validator.message,
            fn: { $0.isEmpty || validator.fn($0) }
        )
    }
}

/// Runs the validators outside of a TextInput (e.g. to enable a wizard step)
func passes(_ validators: [Validator], _ value: String) -> Bool {
    validators.allSatisfy { $0.fn(value) }
}
