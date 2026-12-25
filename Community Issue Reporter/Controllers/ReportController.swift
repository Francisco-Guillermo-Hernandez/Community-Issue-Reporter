//
//  ReportController.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 18/6/26.
//

import Foundation
internal import Combine
import Observation
import FirebaseCrashlytics

@MainActor
@Observable
class ReportController {
    
    var reportId: String = ""
    var isLoading: Bool = false
    var presentAlert: Bool = false
    var alertMessage: String = ""
    var shareableLink: String = ""
    var doneTrigger: Bool = false
    var currentStep: ReportStep = .location
    /// Steps of the current report (the "Facts" step only for contraventions).
    var steps: [ReportStep] = ReportStep.flow(for: .all)
    /// True when /reports/start failed; the wizard offers to retry or leave.
    var presentSessionError: Bool = false
    var groupingResult: CustomizedResponse<[ReportAttachmentGrouping]>? = nil
    
    func startRePorting(_ model: ReportDataModel) async {
        presentSessionError = false
        do {
            if model.report.reportState == .modifying {
                
                guard let reportId = model.report.id else {
                    throw ReportError.noIdentifier
                }
                guard let cityId = model.report.cityId else {
                    throw ReportError.noIdentifier
                }
                
                let reportContainer = model.report.reportContainer ?? ""
                
                /// Get metadata
                let (countryCode, reportSession) = model.getMetadataFromReportId(reportId, reportContainer)
                
                /// Update report session
                model.updateReportSession(reportSession)
                
                /// Set locator using metadata information
                model.setLocator(countryCode: countryCode, cityId: cityId)
                
            } else {
                let result = try await ReportRepository.shared.start()
                model.updateReportSession(result.data)
            }
            
        } catch {
            /// The view went away (e.g. the user navigated back): nothing to report.
            if Task.isCancelled { return }
            
            print("startReporting: ")
            print(error)
            Crashlytics.crashlytics().record(error: error)
            
            /// Without a session the report can't be created, so don't let the
            /// wizard continue silently with stale or empty data.
            presentSessionError = true
        }
    }
    
    func createShareableLink(_ model: ReportDataModel) async throws {
        let url = try await ShareRepository.shared.createShareableLink(using: model)
        shareableLink = url
    }
    
    func createReport(using model: ReportDataModel) async throws {
        guard model.hasActiveSession else {
            throw ReportError.noReportSession
        }
        
        /// Single source of truth: the container used for uploads and headers.
        model.syncReportContainer()
        model.applyContravention()
        
        /// Quick reports set their own mode: anything else comes from the full form.
        if model.report.creationMode == nil {
            model.report.creationMode = .full
        }
        
        let result = try await ReportRepository.shared.create(using: model)
        model.report.id = result
        self.reportId = result
    }
    
    func submitGroupedAttachments(with attachments: [PhotoUploadTracker], using model: ReportDataModel) async throws -> CustomizedResponse<[ReportAttachmentGrouping]>? {
        
        let newAttachments = attachments.filter { !$0.isExisting }
        guard !newAttachments.isEmpty else { return nil }
        
        var reportId = model.buildReportId()
        
        if model.report.reportState == .modifying, let id = model.report.id {
            reportId = id
        }
        
        let payload = newAttachments.map { tracker in
            GroupedAttachmentPayload(
                attachmentContainer: model.reportSession.reportContainer,
                key: tracker.key,
                previewFileName: "preview_\(tracker.name)",
                fileName: tracker.name,
                reportId: reportId,
                notes: ""
            )
        }
        
        return try await ReportRepository.shared.submitGroupedAttachments(attachments: payload)
        
    }
    
    /// Returns whether the changes were saved.
    func modify(using model: ReportDataModel, with attachments: [PhotoUploadTracker]) async -> Bool {
        do {
            guard let id = model.report.id else { throw ReportError.noIdentifier }
            self.reportId = id
            
            /// Without a link there is nothing to share, but the report can be modified.
            shareableLink = model.report.shareUrl ?? ""
            
            model.applyContravention()
            
            print("modified:")
            dump(attachments)
            
            let result = try await ReportRepository.shared.update(model.report)
            if result == .updated {
                _ = try await submitGroupedAttachments(with: attachments, using: model)
            }
            return true
        } catch {
            showAlert(message: error.localizedDescription)
            return false
        }
    }
    
    func submitReport(_ model: ReportDataModel, attachments: [PhotoUploadTracker], onComplete: @escaping () -> Void) {
        Task {
            isLoading = true
            
            model.addAttachments(attachments)
            
            if model.report.reportState == .modifying {
               
                /// Updating elements. If it fails the wizard stays where it is, to try again.
                if await modify(using: model, with: attachments) {
                    MapExplorerController.shared.updateRecent(recentReport(from: model))
                    
                    /// remove elements
                    model.removeAttachments()
                    
                    /// Closure
                    onComplete()
                }
               
            } else {
                
                do {
                    /// Never send a report (or group its attachments) without its own session.
                    guard model.hasActiveSession else {
                        throw ReportError.noReportSession
                    }
                    
                    try await withThrowingTaskGroup(of: Void.self) { group in
                        
                        group.addTask {
                            let result = try await self.submitGroupedAttachments(with: attachments, using: model)
                            if let data = result {
                                await model.setAttachmentId(data.data)
                            }
                            try await self.createReport(using: model)
                        }
                        
                        group.addTask {
                            try await self.createShareableLink(model)
                            
                            if await !UserRepository.shared.isGuestUser() {
                                try await CounterRepository.shared.increase()
                            }
                        }
                        
                        for try await _ in group {
                            /// Iterate the group
                            /// and because its Void it doesn't return nothing
                        }
                    }
                    
                    MapExplorerController.shared.showRecent(recentReport(from: model))
                    
                    /// remove elements
                    model.removeAttachments()
                    
                    /// Increase local counter
                    SettingsStore.shared.reportsCount += 1
                    SettingsStore.shared.lastReportDate = Date()
                    
                    /// Closure
                    onComplete()
                } catch CommonIntercommunicationErrors.invalidPetition(let code) {
                    Crashlytics.crashlytics().setCustomValue(model, forKey: "report_model")

                    showAlert(message: code)
                } catch CommonIntercommunicationErrors.networkError(let error) {
                    Crashlytics.crashlytics().setCustomValue(model, forKey: "report_model")
                    showAlert(message: error)
                } catch CommonIntercommunicationErrors.serverError {
                    Crashlytics.crashlytics().setCustomValue(model, forKey: "report_model")
                    showAlert(message: "Something went wrong, please try again later")
                } catch {
                    Crashlytics.crashlytics().setCustomValue(model, forKey: "report_model")
                    showAlert(message: error.localizedDescription)
                }
            }
            
            isLoading = false
            
        }
     }
     
    
    /// The report that was just sent, for the map: the backend doesn't list it until it is
    /// validated.
    private func recentReport(from model: ReportDataModel) -> MapExplorerReport {
        MapExplorerReport(
            model.report,
            id: reportId,
            cityId: model.locator.cityId,
            shareUrl: shareableLink
        )
    }
    
    private func showAlert(message: String) {
        presentAlert = true
        alertMessage = message
    }

        
    /// Puts the wizard back on the step it starts with and forgets the previous report.
    ///
    /// The controller lives in the wizard's `@State`, which SwiftUI keeps when the
    /// same NavigationLink is opened again; without this, reopening the wizard after
    /// a submission showed the confirmation step with the previous report's code.
    func reset(to step: ReportStep = .location) {
        reportId = ""
        shareableLink = ""
        isLoading = false
        presentAlert = false
        alertMessage = ""
        presentSessionError = false
        groupingResult = nil
        currentStep = step
    }

    func configureSteps(for issueType: IssueTypes) {
        steps = ReportStep.flow(for: issueType)
        if !steps.contains(currentStep) {
            currentStep = steps.first ?? .location
        }
    }
    
    /// Last step with inputs: its button submits the report.
    var lastInputStep: ReportStep {
        steps.last(where: { $0 != .confirmation }) ?? .details
    }
    
    /// 1-based position of the current step in the active flow.
    var currentStepNumber: Int {
        (steps.firstIndex(of: currentStep) ?? 0) + 1
    }
    
    func goNext() {
        if let index = steps.firstIndex(of: currentStep), index + 1 < steps.count {
            currentStep = steps[index + 1]
        }
    }
    
    func goBack() {
        if let index = steps.firstIndex(of: currentStep), index > 0 {
            currentStep = steps[index - 1]
        }
    }
    
    func getNavigationTitle(_ reportState: ReportStates) -> String {
        return reportState == .new ? String(localized: "Create a Report") : String(localized: "Modifying a Report")
    }
    
    var buttonMessage: String {
        currentStep == lastInputStep ? String(localized: "Submit") : String(localized: "Next")
    }
    
    func submit(_ model: ReportDataModel, _ uploadTrackers: [PhotoUploadTracker]) -> Void {
         
        if currentStep == lastInputStep {
           
            submitReport(model, attachments: uploadTrackers) {
                self.goNext()
            }
            
        } else {
            self.goNext()
        }
    }
}



