//
//  ModifyQuickReportView.swift
//  Community Issue Reporter
//

import SwiftUI

/// The full form of a quick report that was just sent. It opens on the photos, what a
/// quick report doesn't have.
struct ModifyQuickReportView: View {
    let report: Report
    /// Called when the changes were saved.
    let onDone: () -> Void
    @State private var model = ReportDataModel.shared

    var body: some View {
        NavigationStack {
            ReportWizardContainer(
                model: model,
                onCompletion: { _, _ in },
                reportToModify: report,
                initialStep: .media,
                onDone: onDone
            )
        }
        .onAppear {
            model.clear()
            /// Only the map of the location step turns it off, and the form skips that step
            model.isLoadingAddress = false
        }
    }
}
