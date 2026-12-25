//
//  QuickReportSheet.swift
//  Community Issue Reporter
//

import CoreLocation
import SwiftUI
import UIKit

/// The popup of a long press on the map: pick what is there and the report is sent.
struct QuickReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var controller: QuickReportController
    @State private var locationManager = LocationManager()
    /// The option that waits for the location permission.
    @State private var waitingOption: QuickReportOption?
    @State private var showLocationAlert = false
    @State private var showOtherProblem = false
    /// The report that was sent, open in the full form.
    @State private var reportToModify: Report?
    /// The full form was completed: the popup closes with it.
    @State private var isFormDone = false
    @State private var isNearReportTipVisible: Bool
    @State private var warningTrigger = false
    @State private var contentHeight: CGFloat = 375
    /// Space for the bar with the close button, which is over the content.
    private let barSpace: CGFloat = .themeSpacing * 20

    init(report: QuickReport) {
        _controller = State(initialValue: QuickReportController(coordinate: report.coordinate, place: report.place))
        _isNearReportTipVisible = State(initialValue: report.isNearReport)
    }

    var body: some View {
        /// The toolbar needs it: without a navigation bar the close button is not shown
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    switch controller.phase {
                    case .choosing:
                        choices
                    case .sending:
                        sending
                    case .submitted:
                        QuickReportSuccessView(
                            title: controller.submittedOption?.title ?? "",
                            placeName: controller.placeName ?? "",
                            reportId: controller.reportId,
                            shareLink: controller.shareLink,
                            onModify: { reportToModify = controller.reportToModify() }
                        )
                    }
                }
                .padding(.horizontal, .themeSpacing * 5)
                .padding(.top, barSpace)
                .padding(.bottom, .themeSpacing * 3)
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.size.height
                } action: { height in
                    contentHeight = height
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .ignoresSafeArea(.container, edges: .top)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .close) {
                        dismiss()
                    }
                    .disabled(controller.phase == .sending)
                    .accessibilityIdentifier("QuickReportCloseButton")
                }
            }
        }
        .modifier(SheetHeightModifier(height: contentHeight))
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(controller.phase == .sending)
        .sensoryFeedback(.success, trigger: controller.phase == .submitted)
        .sensoryFeedback(.warning, trigger: warningTrigger)
        .task {
            if isNearReportTipVisible {
                warningTrigger.toggle()
                AccessibilityNotification.Announcement(String(localized: "There is already a report here")).post()
            }
            if controller.locator == nil {
                await controller.resolvePlace()
            }
        }
        .onChange(of: locationManager.authorizationStatus) {
            /// The user answered the permission request
            if let waitingOption {
                select(waitingOption)
            }
        }
        .alert(String(localized: "Location Permission"), isPresented: $showLocationAlert) {
            Button(String(localized: "Settings"), role: .cancel) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button(String(localized: "Cancel"), role: .destructive) {}
        } message: {
            Text(String(localized: "Please enable location permissions in settings."))
        }
        .alert(String(localized: "We couldn't send your report"), isPresented: $controller.presentError) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(String(localized: "Check your connection and try again."))
        }
        .fullScreenCover(isPresented: $showOtherProblem, onDismiss: closeIfFormDone) {
            OtherProblemReportView(coordinate: controller.coordinate, locator: controller.locator) {
                isFormDone = true
                showOtherProblem = false
            }
        }
        .fullScreenCover(item: $reportToModify, onDismiss: closeIfFormDone) { report in
            ModifyQuickReportView(report: report) {
                isFormDone = true
                reportToModify = nil
            }
        }
    }

    private func closeIfFormDone() {
        if isFormDone { dismiss() }
    }

    // MARK: - Popup

    private var choices: some View {
        VStack(alignment: .leading, spacing: .themeSpacing * 4) {
            VStack(alignment: .leading, spacing: .themeSpacing) {
                Text(String(localized: "What do you see here?"))
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                placeDescription
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if isNearReportTipVisible {
                ExistingReportTip(onClose: { isNearReportTipVisible = false })
                    .frame(maxWidth: .infinity)
            }

            HStack(alignment: .top, spacing: .themeSpacing * 3) {
                ForEach(QuickReportOption.allCases) { option in
                    optionButton(option)
                }
            }
            .disabled(controller.locator == nil || waitingOption != nil)
            .opacity(controller.locator == nil ? 0.5 : 1)

            ThemedButton(
                message: String(localized: "Other problem"),
                /// The full form has its own way to pick the location: no permission needed
                action: { showOtherProblem = true },
                type: .outline,
                style: .normal,
                icon: "ellipsis.circle"
            )
            .accessibilityIdentifier("QuickReportOtherButton")
        }
    }

    @ViewBuilder
    private var placeDescription: some View {
        switch controller.place {
        case .resolving:
            Text(String(localized: "Looking up the address…"))
        case .found(_, let name):
            Text(name)
                .lineLimit(2)
        case .notSupported:
            Text(String(localized: "This country is not supported at the moment."))
        case .failed:
            HStack {
                Text(String(localized: "We couldn't find the address of this place."))
                Button(String(localized: "Retry")) {
                    Task { await controller.resolvePlace() }
                }
            }
        }
    }

    private func optionButton(_ option: QuickReportOption) -> some View {
        Button {
            select(option)
        } label: {
            VStack(spacing: .themeSpacing * 2) {
                Image(option.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                Text(option.title)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, .themeSpacing * 3)
            .padding(.horizontal, .themeSpacing)
            .background(Color.theme.cardBackground, in: .rect(cornerRadius: .themeRadius * 1.5))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("QuickReport-\(option.rawValue)")
    }

    private var sending: some View {
        VStack(spacing: .themeSpacing * 4) {
            ProgressView()
                .controlSize(.large)
            Text(String(localized: "Sending your report…"))
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, .themeSpacing * 8)
    }

    // MARK: - Flow

    /// Sends the report once the app is allowed to use the location.
    private func select(_ option: QuickReportOption) {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            waitingOption = nil
            Task { await controller.submit(option) }
        case .notDetermined:
            /// `onChange` continues once the user answers
            waitingOption = option
            locationManager.requestAuthorization()
        default:
            /// Tapping the option again is needed after coming back from Settings
            waitingOption = nil
            showLocationAlert = true
        }
    }
}

/// Makes the sheet follow the height of its content, also while it opens.
///
/// The sheet only moves if the previous height is still available when the new one is selected,
/// and if this state is not in the view of the sheet itself.
private struct SheetHeightModifier: ViewModifier {
    let height: CGFloat
    @State private var selection: PresentationDetent
    @State private var detents: Set<PresentationDetent>

    init(height: CGFloat) {
        self.height = height
        _selection = State(initialValue: .height(height))
        _detents = State(initialValue: [.height(height)])
    }

    func body(content: Content) -> some View {
        content
            .presentationDetents(detents, selection: $selection)
            .onChange(of: height) { _, newHeight in
                detents.insert(.height(newHeight))
                selection = .height(newHeight)
            }
            .task(id: height) {
                /// Once it moved, the previous heights go away: nobody should drag the sheet to them
                try? await Task.sleep(for: .milliseconds(500))
                if !Task.isCancelled { detents = [selection] }
            }
    }
}
