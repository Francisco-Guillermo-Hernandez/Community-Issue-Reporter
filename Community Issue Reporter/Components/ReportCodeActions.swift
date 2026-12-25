//
//  ReportCodeActions.swift
//  Community Issue Reporter
//

import SwiftUI
import UIKit

/// The code of a report that was sent, with the buttons to copy it and to share the report.
struct ReportCodeActions: View {
    let reportId: String
    /// Path of the shareable link. Without one there is nothing to share.
    let shareLink: String
    @State private var showCopiedCodeMicroInteraction: Bool = false

    var body: some View {
        VStack(spacing: .themeSpacing * 3) {
            VStack {
                Text(reportId)
                    .font(.system(.caption, design: .monospaced))
                    .kerning(0.69)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("report-code-text")
                    .id(reportId)

            }
            .padding()
            .padding(.horizontal)
            .background(Color.theme.cardBackground)
            .contentShape(RoundedRectangle(cornerRadius: .themeRadius * 1, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: .themeRadius * 1, style: .continuous))
            .glassEffect( in: RoundedRectangle(cornerRadius: .themeRadius * 1, style: .continuous))

            HStack {
                ThemedButton(
                    message: message,
                    action: copyToPasteboard,
                    type: .outline,
                    style: .normal,
                    icon: icon
                )
                .id(WizardElements.copyCodeButton)
                .accessibilityIdentifier("copy-report-code")

                if !shareLink.isEmpty {
                    ThemedButton(
                        message: String(localized: "Share Report"),
                        action: {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            shareFromClosure(item: buildShareURL(for: shareLink))
                        },
                        type: .outline,
                        style: .normal,
                        icon: "square.and.arrow.up"
                    )
                    .accessibilityIdentifier("share-report")
                }
            }
        }
    }

    // MARK: - Logic

    private var message: String {
        showCopiedCodeMicroInteraction ? String(localized: "Copied!") : String(localized: "Copy report code")
    }

    private var icon: String {
        showCopiedCodeMicroInteraction ? "checkmark" : "document.on.document"
    }

    private func copyToPasteboard() -> Void {
        UIPasteboard.general.string = reportId

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
          showCopiedCodeMicroInteraction = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                showCopiedCodeMicroInteraction = false
            }
        }
    }
}
