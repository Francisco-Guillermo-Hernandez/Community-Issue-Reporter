//
//  PartyFormSection.swift
//  Community Issue Reporter
//
//  Inputs of a person or business involved in a contravention: the complainant
//  (who reports) or the offender (who the report is about).
//

import SwiftUI

/// Focus/scroll identifiers of each input, per role.
struct PartyFieldIds {
    let firstName: WizardElements
    let lastName: WizardElements
    let businessName: WizardElements?
    let document: WizardElements
    let phone: WizardElements
    let email: WizardElements

    static let complainant = PartyFieldIds(
        firstName: .complainantFirstName,
        lastName: .complainantLastName,
        businessName: nil,
        document: .complainantDocument,
        phone: .complainantPhone,
        email: .complainantEmail
    )

    static let offender = PartyFieldIds(
        firstName: .offenderFirstName,
        lastName: .offenderLastName,
        businessName: .offenderBusinessName,
        document: .offenderDocument,
        phone: .offenderPhone,
        email: .offenderEmail
    )
}

struct PartyFormSection: View {
    @Bindable var party: PartyForm
    let fields: PartyFieldIds
    /// The complainant must be identified and reachable; the offender may be
    /// unknown or a business, and all of its data except the name is optional.
    let isComplainant: Bool
    @FocusState.Binding var focusedField: WizardElements?

    /// UI state for TextInput; the step uses PartyForm's validation.
    @State private var isFirstNameValid: Bool = false
    @State private var isLastNameValid: Bool = false
    @State private var isBusinessNameValid: Bool = false
    @State private var isDocumentValid: Bool = false
    @State private var isPhoneValid: Bool = true
    @State private var isEmailValid: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            if !isComplainant {
                Toggle(String(localized: "I don't know who it is"), isOn: $party.isUnknown.animation())
                    .font(.subheadline)
            }

            if !party.isUnknown {

                if !isComplainant {
                    Picker(String(localized: "It's a"), selection: $party.entityKind.animation()) {
                        Text(String(localized: "Person")).tag(EntityKind.individual)
                        Text(String(localized: "Business")).tag(EntityKind.business)
                    }
                    .pickerStyle(.segmented)
                }

                if party.entityKind == .business, let businessNameId = fields.businessName {
                    TextInput(
                        name: String(localized: "e.g. Bar La Esquina"),
                        label: String(localized: "Business name"),
                        validators: businessNameValidator,
                        regex: .customPattern(businessNameRegex),
                        isValid: $isBusinessNameValid,
                        value: $party.businessName
                    )
                    .id(businessNameId)
                    .focused($focusedField, equals: businessNameId)
                } else {
                    TextInput(
                        name: String(localized: "First name"),
                        label: String(localized: "First name"),
                        validators: personNameValidator,
                        regex: .customPattern(personNameRegex),
                        isValid: $isFirstNameValid,
                        value: $party.firstName
                    )
                    .textContentType(isComplainant ? .givenName : nil)
                    .id(fields.firstName)
                    .focused($focusedField, equals: fields.firstName)

                    TextInput(
                        name: String(localized: "Last name"),
                        label: isComplainant
                            ? String(localized: "Last name")
                            : String(localized: "Last name (optional)"),
                        validators: isComplainant ? personNameValidator : optionalValidators(personNameValidator),
                        regex: .customPattern(personNameRegex),
                        isValid: $isLastNameValid,
                        value: $party.lastName
                    )
                    .textContentType(isComplainant ? .familyName : nil)
                    .id(fields.lastName)
                    .focused($focusedField, equals: fields.lastName)
                }

                /// Identity document
                Picker(String(localized: "Document type"), selection: $party.documentType) {
                    ForEach(DocumentType.allCases) { type in
                        Text(type.name).tag(type)
                    }
                }
                .pickerStyle(.segmented)

                TextInput(
                    name: party.documentType.placeholder,
                    label: isComplainant
                        ? party.documentType.description
                        : String(localized: "\(party.documentType.description) (optional)"),
                    validators: isComplainant
                        ? documentNumberValidator(for: party.documentType)
                        : optionalValidators(documentNumberValidator(for: party.documentType)),
                    regex: .customPattern(party.documentType.allowedCharacters),
                    isValid: $isDocumentValid,
                    value: $party.documentNumber,
                    resetTrigger: party.documentType
                )
                .keyboardType(party.documentType == .dui ? .numbersAndPunctuation : .asciiCapable)
                .id(fields.document)
                .focused($focusedField, equals: fields.document)

                /// Contact
                TextInput(
                    name: "7000-0000",
                    label: String(localized: "Phone (optional)"),
                    validators: optionalValidators(phoneValidator),
                    regex: .customPattern(phoneRegex),
                    isValid: $isPhoneValid,
                    value: $party.phoneNumber
                )
                .keyboardType(.phonePad)
                .textContentType(isComplainant ? .telephoneNumber : nil)
                .id(fields.phone)
                .focused($focusedField, equals: fields.phone)

                TextInput(
                    name: String(localized: "name@email.com"),
                    label: String(localized: "Email (optional)"),
                    validators: optionalValidators(emailValidator),
                    regex: .customPattern(emailCharactersRegex),
                    isValid: $isEmailValid,
                    value: $party.email
                )
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .textContentType(isComplainant ? .emailAddress : nil)
                .id(fields.email)
                .focused($focusedField, equals: fields.email)

                if isComplainant && !party.hasContact {
                    Text(String(localized: "Add a phone number or an email so the municipality can contact you."))
                        .font(.caption)
                        .foregroundStyle(Color.theme.destructive)
                }
            }
        }
    }
}
