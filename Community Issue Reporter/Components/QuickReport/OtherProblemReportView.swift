//
//  OtherProblemReportView.swift
//  Community Issue Reporter
//

import SwiftUI

/// The full report flow, for what the quick options don't cover, at the place picked on the
/// map. The location step is already done, so the form opens on the photos.
struct OtherProblemReportView: View {
    let coordinate: Coordinate
    /// City and address of the place. Without them the form opens on the location step, whose
    /// map looks them up.
    let locator: Locator?
    /// Called when the report was sent.
    let onDone: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var model = ReportDataModel.shared

    private let columns: [GridItem] = [
        GridItem(.flexible(), spacing: .themeSpacing * 3),
        GridItem(.flexible(), spacing: .themeSpacing * 3)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: .themeSpacing * 3) {
                    ForEach(mattersToResolve) { matter in
                        NavigationLink {
                            ReportWizardContainer(
                                model: model,
                                onCompletion: { _, _ in },
                                matter: matter,
                                initialCoordinate: coordinate,
                                initialLocator: locator,
                                initialStep: locator == nil ? .location : .media,
                                onDone: onDone
                            )
                        } label: {
                            CardView(matter: matter)
                        }
                    }
                }
                .padding(.horizontal)
            }
            .background(Color.theme.background)
            .navigationTitle("Report")
            .navigationSubtitle("what do you want to report?")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
            }
            /// The map of the wizard starts on the picked place from its first frame
            .onAppear {
                model.clear()
                model.updateCoordinate(coordinate)
            }
        }
    }
}
