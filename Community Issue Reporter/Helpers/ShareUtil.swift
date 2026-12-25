//
//  Share.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 7/6/26.
//

import UIKit

func shareFromClosure(item: URL?) {
       guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
             let rootViewController = windowScene.windows.first?.rootViewController else {
           return
       }
       
       /// Only the controller on top can present, and there may be a sheet open
       var presenter = rootViewController
       while let presented = presenter.presentedViewController, !presented.isBeingDismissed {
           presenter = presented
       }
       
       let activityVC = UIActivityViewController(activityItems: [item as Any], applicationActivities: nil)
       
       // Needed for iPad compatibility to prevent crashing
       if let popoverController = activityVC.popoverPresentationController {
           popoverController.sourceView = presenter.view
           popoverController.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
           popoverController.permittedArrowDirections = []
       }
       
       presenter.present(activityVC, animated: true)
   }
