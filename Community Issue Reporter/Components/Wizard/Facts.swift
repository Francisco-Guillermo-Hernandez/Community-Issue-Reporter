//
//  Facts.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 25/11/26.
//

import SwiftUI


// MARK: - View
/// "Facts" step, only shown for contraventions (coexistence issues between
/// neighbors). Replaces the paper form the municipality asks to fill by hand.
struct FactsView: View {
    @Bindable var model: ReportDataModel
    @FocusState.Binding var focusedField: WizardElements?

    /// TextInput needs a binding to report its state; the step itself is
    /// enabled by `ContraventionForm.isValid`, which runs the same validators.
    @State private var isFactsValid: Bool = false
    @State private var isRecurrenceValid: Bool = true

    init(_ model: ReportDataModel, _ focusedField: FocusState<WizardElements?>.Binding) {
        self.model = model
        self._focusedField = focusedField
    }

    var body: some View {
        @Bindable var form = model.contraventionForm

        VStack(alignment: .leading, spacing: 20) {

            /// What happened
            TextInput(
                name: String(localized: "e.g. Every night the neighbor plays loud music until 2 a.m."),
                label: String(
                    localized: "Describe what happened",
                    comment: "FactsView: description of the facts"
                ),
                validators: factsValidator,
                regex: .customPattern(factsRegex),
                axis: .vertical,
                isValid: $isFactsValid,
                value: $form.facts
            )
            .id(WizardElements.contraventionFacts)
            .focused($focusedField, equals: .contraventionFacts)

            /// When it happened
            FormSection(
                title: String(localized: "When did it happen?"),
                icon: "calendar.badge.clock"
            ) {
                DatePicker(
                    String(localized: "Date and time"),
                    selection: $form.occurredAt,
                    in: ...Date(),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .font(.subheadline)

                Toggle(String(localized: "It happens repeatedly"), isOn: $form.isRecurring.animation())
                    .font(.subheadline)

                if form.isRecurring {
                    TextInput(
                        name: String(localized: "e.g. Every weekend"),
                        label: String(localized: "How often? (optional)"),
                        validators: recurrenceNotesValidator,
                        regex: .customPattern(factsRegex),
                        axis: .vertical,
                        isValid: $isRecurrenceValid,
                        value: $form.recurrenceNotes
                    )
                    .id(WizardElements.contraventionRecurrence)
                    .focused($focusedField, equals: .contraventionRecurrence)
                }
            }

            /// Who reports
            FormSection(
                title: String(localized: "Your information"),
                icon: "person.text.rectangle"
            ) {
                Toggle(String(localized: "Report anonymously"), isOn: $form.isAnonymous.animation())
                    .font(.subheadline)

                if form.isAnonymous {
                    Text(String(localized: "Your data won't be sent. The municipality may not be able to follow up the case without a way to contact you."))
                        .font(.caption)
                        .foregroundStyle(Color.theme.foreground.opacity(0.7))
                } else {
                    PartyFormSection(
                        party: form.complainant,
                        fields: .complainant,
                        isComplainant: true,
                        focusedField: $focusedField
                    )
                }
            }

            /// Who it is about
            FormSection(
                title: String(localized: "Who is it about?"),
                icon: "person.crop.circle.badge.questionmark"
            ) {
                PartyFormSection(
                    party: form.offender,
                    fields: .offender,
                    isComplainant: false,
                    focusedField: $focusedField
                )
            }

            Text(String(localized: "This information is only shared with you and the municipality, it isn't shown publicly."))
                .font(.caption)
                .foregroundStyle(Color.theme.foreground.opacity(0.7))
        }
        .task {
            focusedField = .contraventionFacts
        }
        .padding(.top, 4)
    }
}

// MARK: - Section container
private struct FormSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(Color.theme.foreground)

            content
        }
        .tint(Color.theme.primary)
    }
}

// MARK: - Preview
#Preview {
    @Previewable @FocusState var focusedField: WizardElements?
    let model: ReportDataModel = ReportDataModel.shared
    model.setMatterToSolve(mattersToResolve.last!)
    return ScrollView {
        FactsView(model, $focusedField)
            .padding()
    }
}
