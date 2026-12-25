//
//  QuickReportSuccessView.swift
//  Community Issue Reporter
//

import SwiftUI

/// Short version of `ConfirmationView` for a quick report.
struct QuickReportSuccessView: View {
    let title: String
    let placeName: String
    let reportId: String
    let shareLink: String
    /// Opens the report to add photos to it, or to change its data.
    let onModify: () -> Void
    @State private var isAnimating: Bool = true

    var body: some View {
        VStack(spacing: .themeSpacing * 4) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .symbolColorRenderingMode(.gradient)
                .foregroundStyle(
                    Color.white,
                    Color.green,
                    Color.green
                )
                .symbolEffect(.drawOn, isActive: isAnimating)
                .task {
                    try? await Task.sleep(for: .milliseconds(385))
                    isAnimating = false
                }
                .accessibilityHidden(true)

            Text(String(localized: "Your report has been submitted"))
                .font(.title2)
                .bold()
                .multilineTextAlignment(.center)

            Text(verbatim: "\(title) · \(placeName)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            ReportCodeActions(reportId: reportId, shareLink: shareLink)

            ThemedButton(
                message: String(localized: "Modify report"),
                action: onModify,
                type: .secondary,
                style: .prominent,
                icon: "camera"
            )
            .accessibilityIdentifier("QuickReportModifyButton")
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    QuickReportSuccessView(
        title: "Bache",
        placeName: "Cuscatancingo",
        reportId: "SV-SS-20260619-ro7kMoZIYwqoD0XL",
        shareLink: "/hOJgzH9zfAKHeToZ/report/20260701/SS/SV/baches",
        onModify: {}
    )
    .padding()
}
