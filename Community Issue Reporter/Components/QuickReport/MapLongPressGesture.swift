//
//  MapLongPressGesture.swift
//  Community Issue Reporter
//

import SwiftUI
import UIKit

/// A long press that leaves the map free to be panned and zoomed. SwiftUI's own
/// `LongPressGesture` doesn't tell where the press happened.
struct MapLongPressGesture: UIGestureRecognizerRepresentable {
    /// Called with the pressed point, in global coordinates.
    let onLongPress: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.5
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        guard recognizer.state == .began else { return }
        onLongPress(context.converter.location(in: .global))
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
