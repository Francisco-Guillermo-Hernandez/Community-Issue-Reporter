//
//  ReportWizardContainer.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 15/6/26.
//

import SwiftUI
internal import Combine


// MARK: - Main Container

struct ReportWizardContainer: View {
    @Bindable var model: ReportDataModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @State private var controller: ReportController
    @FocusState private var focusedField: WizardElements?
    /// Asks before leaving the wizard with data that would be lost.
    @State private var showLeaveConfirmation: Bool = false
    /// Drives the "hide keyboard" button next to Next/Submit.
    @State private var isKeyboardVisible: Bool = false

    var showCancelButton: Bool = false
    var onCompletion: (String, AlertType) -> Void
    var reportToModify: Report? = nil
    /// Matter chosen for a new report. The wizard resets the model with it before
    /// requesting a session, so both happen in a guaranteed order.
    var matter: MatterToSolve? = nil
    /// Place already picked on the map for a new report.
    var initialCoordinate: Coordinate? = nil
    /// City and address of that place, when they are already known.
    var initialLocator: Locator? = nil
    /// Step the wizard opens with.
    var initialStep: ReportStep = .location
    /// Replaces the dismissal of "Done", when leaving has to close more than the wizard.
    var onDone: (() -> Void)? = nil
    
    init(
        model: ReportDataModel,
        onCompletion: @escaping (String, AlertType) -> Void,
        showCancelButton: Bool = false,
        reportToModify: Report? = nil,
        matter: MatterToSolve? = nil,
        initialCoordinate: Coordinate? = nil,
        initialLocator: Locator? = nil,
        initialStep: ReportStep = .location,
        onDone: (() -> Void)? = nil
    ) {
        self.model = model
        self.onCompletion = onCompletion
        self.showCancelButton = showCancelButton
        self.reportToModify = reportToModify
        self.matter = matter
        self.initialCoordinate = initialCoordinate
        self.initialLocator = initialLocator
        self.initialStep = initialStep
        self.onDone = onDone
        let controller = ReportController()
        /// From the first frame: the map of the location step looks up its address on sight
        controller.currentStep = initialStep
        self.controller = controller
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            /// Screen Background
            Color.theme.background
                .ignoresSafeArea()
           
            /// Top Glow Gradient representing the active step color
            controller.currentStep.color
                .opacity(0.12)
                .frame(height: 280)
                .mask(
                    LinearGradient(
                        colors: [.white, .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .blur(radius: 20)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                
                /// STEP FLOW
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            ForEach(controller.steps, id: \.self) { step in
                                StepCardView(
                                    step: step,
                                    currentStep: controller.currentStep,
                                    metadata: stepsMetadata[step.metadataKey],
                                    state: model.report.reportState
                                ) {
                                    Group {
                                        switch step {
                                        case .location:
                                            LocationStepView(model)
                                        case .media:
                                            MediaStepView(model, $model.uploadTrackers)
                                                /// The wizard can open here, before its session arrives
                                                .disabled(!isSessionReady)
                                        case .facts:
                                            FactsView(model, $focusedField)
                                        case .details:
                                            DetailsView(model, $focusedField)
                                        case .facts:
                                            FactsView(model, $focusedField)
                                        case .confirmation:
                                            ConfirmationView(
                                                id: $controller.reportId,
                                                url: $controller.shareableLink
                                            )
                                        }
                                    }
                                }
                                .id(step)
                                .onTapGesture {
                                    guard controller.currentStep != .confirmation, step != .confirmation else { return }
                                    
                                    if model.report.reportState == .modifying || step < controller.currentStep {
                                        withAnimation(.snappy(duration: 0.45, extraBounce: 0.08)) {
                                            controller.currentStep = step
                                        }
                                    }
                                }
                                /// Smoothly animate the transitions of layout changes and background gradient
                                .animation(.snappy(duration: 0.45, extraBounce: 0.08), value: controller.currentStep)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                    }
                    .scrollEdgeEffectStyle(.soft, for: .top)
                    .scrollEdgeEffectStyle(.soft, for: .bottom)
                    /// Scrolling down the form hides the keyboard
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: controller.currentStep) { _, newValue in
                        if newValue == .confirmation {
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                withAnimation(.snappy(duration: 0.45, extraBounce: 0.08)) {
                                    proxy.scrollTo(WizardElements.final, anchor: .bottom)
                                }
                            }
                        } else {
                            withAnimation(.snappy(duration: 0.45, extraBounce: 0.08)) {
                                proxy.scrollTo(newValue, anchor: .center)
                            }
                        }
                    }
                    .onChange(of: focusedField) { _, newField in
                           if let fieldToScroll = newField {
                               /// Slight delay allows the keyboard to present fully before calculating the scroll geometry
                               DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                                   withAnimation(.snappy(duration: 0.45, extraBounce: 0.08)) {
                                      
                                    proxy.scrollTo(fieldToScroll, anchor: .center)
                                }
                            }
                        }
                    }
                }
            
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            wizardFooter()
                .padding(.horizontal)
                .padding(.top, 36)
                .padding(.bottom)
                .background(
                    LinearGradient(
                        stops: [
                            .init(color:  .black.opacity(0.0), location: 0),
                            .init(color: colorScheme == .dark ? .black.opacity(0.8) : .white.opacity(0.8), location: 0.3),
                            .init(color: colorScheme == .dark ? .black : .white, location: 0.7)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                )
        }
        .navigationTitle(controller.getNavigationTitle(model.report.reportState))
        .navigationSubtitle(String(localized: "Step \(controller.currentStepNumber) of \(controller.steps.count)"))
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.impact(weight: .light, intensity: 0.6), trigger: controller.currentStep) { oldValue, newValue in
            return newValue > oldValue
        }
        /// Custom back button so leaving can be confirmed; swipe-back is blocked
        /// while there is progress to lose (it would skip the confirmation).
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: attemptToLeave) {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel(String(localized: "Back"))
                .accessibilityIdentifier("ReportWizardBackButton")
            }

        }
        .enableInteractivePopGesture(!hasProgressToLose)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isKeyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isKeyboardVisible = false
        }
        .alert(
            String(localized: "Leave this report?", comment: "Report wizard: title of the alert shown when leaving with unsaved data"),
            isPresented: $showLeaveConfirmation
        ) {
            Button(String(localized: "Leave", comment: "Report wizard: discard the report and leave"), role: .destructive) {
                model.clear()
                dismiss()
            }
            Button(String(localized: "Keep editing", comment: "Report wizard: stay in the report"), role: .cancel) { }
        } message: {
            Text(String(localized: "The information you entered will be lost.", comment: "Report wizard: message of the alert shown when leaving with unsaved data"))
        }
        .sensoryFeedback(.success, trigger: controller.doneTrigger)
        /// A report being modified keeps its place, wherever the user is now
        .environment(\.isReportLocationPreset, initialCoordinate != nil || reportToModify != nil)
        .task {
            /// Start every new wizard session from the first step, even when SwiftUI
            /// reuses this view's state from a previous (already submitted) report.
            controller.reset(to: initialStep)

            if let reportToModify {
                model.prepareForModification(reportToModify)
                if let matter = mattersToResolve.first(where: { $0.id == reportToModify.matterToSolveId }) {
                    model.setMatterToSolve(matter)
                }
            } else if let matter {
                /// Reset leftovers from a previous report *before* asking for a new
                /// session. Doing it here (not in a separate .task) avoids clear()
                /// wiping the container that startRePorting just set.
                model.clear()
                model.setMatterToSolve(matter)
                
                if let initialCoordinate {
                    model.setPlace(initialCoordinate, locator: initialLocator)
                }
            }
            
            /// The flow depends on the matter: contraventions add the "Facts" step.
            controller.configureSteps(for: model.report.issueType)
            
            await self.controller.startRePorting(model)
            
            if model.report.reportState == .modifying {
                model.uploadTrackers = model.getAttachmentsAsTrackers()
            }
        }
        .alert("Status Update", isPresented: $controller.presentAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(controller.alertMessage)
        }
        .alert(String(localized: "We couldn't start your report"), isPresented: $controller.presentSessionError) {
            Button(String(localized: "Retry")) {
                Task { await controller.startRePorting(model) }
            }
            Button(String(localized: "Cancel"), role: .cancel) {
                dismiss()
            }
        } message: {
            Text(String(localized: "Check your connection and try again."))
        }
    }
    
    // MARK: - Subviews
    @ViewBuilder
    private func wizardHeader() -> some View {
        VStack(spacing: .themeSpacing * 3) {
            
            HStack {
                Text(String(localized: "Step \(controller.currentStepNumber) of \(controller.steps.count)"))
                    .font(.headline)
                    .foregroundColor(Color.theme.foreground)
            }
            
            ProgressView(value: Double(controller.currentStepNumber), total: Double(controller.steps.count))
                .shimmering()
                .tint(controller.currentStep.color)
                .background(Color.theme.inputBorder)
                .scaleEffect(x: 1, y: 1.2, anchor: .center)
        }
    }
    
    @ViewBuilder
    private func wizardFooter() -> some View {
        HStack(spacing: 12) {
            if controller.currentStep < .confirmation {
                
                ThemedButton(
                    message: controller.buttonMessage,
                    action: {
                        controller.submit(model, model.uploadTrackers)
                    },
                    type: .secondary,
                    style: .prominent,
                    icon: "",
                    isLoading: isLoading
                )
                .disabled(disableButton)
                .accessibilityIdentifier("Report\(controller.currentStep.rawValue)Button")
                .accessibilityLabel(controller.buttonMessage)

                /// Lets users close the keyboard (the phone number pad has no
                /// return key). Lives in the footer, which stays above the keyboard;
                /// a `.keyboard` toolbar item rendered empty on some steps.
                if isKeyboardVisible {
                    Button(action: dismissKeyboard) {
                        Image(systemName: "keyboard.chevron.compact.down")
                            .font(.title3)
                            .foregroundStyle(Color.theme.foreground)
                            .frame(width: 54, height: 54)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel(String(localized: "Hide keyboard", comment: "Report wizard: button above the keyboard that closes it"))
                    .accessibilityIdentifier("ReportWizardHideKeyboardButton")
                    .transition(.scale.combined(with: .opacity))
                }
                
            } else {
                ThemedButton(
                    message: String(localized: "Done"),
                    action: done,
                    type: .secondary,
                    style: .prominent
                )
                .accessibilityIdentifier("ReportDoneButton")
               
            }
        }
        .animation(.snappy(duration: 0.25), value: isKeyboardVisible)
    }
  
    
    // MARK: - computed validations
    
    var isLoading: Binding<Bool> {
        Binding<Bool> (
            get: {
                controller.isLoading || model.isLoadingAddress
            },
            set: { _ in
                /// Is not necessary
            }
        )
    }
    
    var isLocationStepReadyToContinue: Bool {
        model.isDifferentLocation && !model.locator.cityId.isEmpty && isSessionReady
    }
    
    /// New reports need a session from /reports/start before uploading pictures.
    var isSessionReady: Bool {
        model.report.reportState == .modifying || model.hasActiveSession
    }
 
    var isReadyToContinue: Bool {
        !model.uploadTrackers.isEmpty && model.uploadTrackers.allSatisfy { $0.phase == .success }
    }
    
    var areDetailsValid: Bool {
        model.isTitleValid && model.isDescriptionValid && model.isAddressValid
    }
    
    var disableButton: Bool {
        switch controller.currentStep {
            case .location: return !isLocationStepReadyToContinue
            case .details: return !areDetailsValid
            case .facts: return !model.contraventionForm.isValid
            case .media: return !isReadyToContinue
            case .facts: return true
            case .confirmation: return false
        }
    }
    
    /// True when leaving now would discard something the user did.
    var hasProgressToLose: Bool {
        /// Already submitted: nothing to lose.
        guard controller.currentStep != .confirmation else { return false }
        /// Editing an existing report: any step may hold unsaved changes.
        if model.report.reportState == .modifying { return true }
        /// Opened past the location and still untouched: the place is not lost, it was
        /// picked on the map this wizard was opened from.
        if initialLocator != nil, controller.currentStep == initialStep,
           model.report.coordinate == initialCoordinate, model.uploadTrackers.isEmpty,
           model.report.title.isEmpty, model.report.description.isEmpty {
            return false
        }
        return controller.currentStep != .location || model.isDifferentLocation
    }

    func dismissKeyboard() {
        focusedField = nil
        /// Not every field is bound to `focusedField` (e.g. the parties form),
        /// so also resign whatever text field is active.
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    func attemptToLeave() {
        if hasProgressToLose {
            showLeaveConfirmation = true
        } else {
            dismiss()
        }
    }

    func done() {
        controller.doneTrigger.toggle()
        model.clear()
        if let onDone {
            onDone()
        } else {
            dismiss()
        }
    }
}


#Preview() {
    let model: ReportDataModel = ReportDataModel.shared
    model.setMatterToSolve(mattersToResolve.first!)
    return NavigationStack {
        ReportWizardContainer(model: model, onCompletion: { data, type in
            
        }, showCancelButton: true)
        .environment(SettingsStore())
    }
}
