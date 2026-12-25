//
//  ConfirmationView.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 15/6/26.
//

import SwiftUI

struct ConfirmationView: View {
    @State private var isAnimating: Bool = true
    
    @Binding var id: String
    @Binding var url: String
    var body: some View {
        VStack(spacing: .themeSpacing * 6) {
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
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.385) {
                            isAnimating = false
                        }
                    }
                
                Text(String(localized: "Your report has been submitted"))
                    .font(.title2)
                    .bold()
                    
                Text(String(localized: "Please wait for the report to be reviewed. \n We will notify you in each step of the process."))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                   
                Text(String(localized: "Response time can vary depending on the institution, severity and type of the report."))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                Text(String(localized: "Meanwhile, you can copy report code or share it with others."))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    
            }
            
            ReportCodeActions(reportId: id, shareLink: url)
            
            Color.clear
                .frame(height: 1)
                .id(WizardElements.final)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 100)
        .padding(.vertical, 12)
    }
}

#Preview {
    @Previewable
    @State var code: String = "SV-SS-20260619-ro7kMoZIYwqoD0XL"
    
    @Previewable
    @State var shareLink: String = "/hOJgzH9zfAKHeToZ/report/20260701/SS/SV/arboles-caidos"
    
    NavigationStack {
       ScrollView {
           ConfirmationView(id: $code, url: $shareLink)
        }
       .background(Color.theme.background)
    }
    
}
