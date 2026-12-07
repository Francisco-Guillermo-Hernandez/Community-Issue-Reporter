//
//  View+Extension.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 1/3/26.
//

import SwiftUI

extension View {
    @ViewBuilder
    func optionalGlassEffect(_ colorScheme: ColorScheme, cornerRadius: CGFloat = 30) -> some View {
        let backgroundColor = colorScheme == .dark ? Color.black : Color.white
        
        if #available(iOS 26, *) {
            self
                .glassEffect(.clear.tint(backgroundColor.opacity(0.75)).interactive(), in: .rect(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self
                .background {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(backgroundColor)
                }
        }
    }
    
    @ViewBuilder
    func optionalGlassWithShape(_ colorScheme: ColorScheme, shape: some Shape) -> some View {
        let backgroundColor = colorScheme == .dark ? Color.black : Color.white
        
        if #available(iOS 26, *) {
            
            self
                .glassEffect(.clear.tint(backgroundColor.opacity(0.45)).interactive(), in: shape)
        } else {
            self
                .background {
                    shape
                        .fill(backgroundColor)
                }
        }
    }
}

// MARK: - Extension to transform a View to a UIImage
extension View {
    func asImage() -> UIImage? {
        let controller = UIHostingController(
            rootView: self.edgesIgnoringSafeArea(.all)
        )
        let view = controller.view

        let targetSize = CGSize(width: 200, height: 200)  // Fixed size for avatars
        view?.bounds = CGRect(origin: .zero, size: targetSize)
        view?.backgroundColor = .clear

        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            view?.drawHierarchy(
                in: CGRect(origin: .zero, size: targetSize),
                afterScreenUpdates: true
            )
        }
    }
}


extension UIDevice {
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
}

// MARK: - Extension to re-enable interactive pop gesture when navigation bar is hidden
private struct EnableInteractivePopGesture: UIViewControllerRepresentable {
    /// When false the swipe-back gesture is blocked (e.g. a form with unsaved data).
    var isEnabled: Bool = true

    func makeUIViewController(context: Context) -> UIViewController {
        let controller = InteractivePopViewController()
        controller.isPopEnabled = isEnabled
        return controller
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        (uiViewController as? InteractivePopViewController)?.isPopEnabled = isEnabled
    }

    private class InteractivePopViewController: UIViewController, UIGestureRecognizerDelegate {
        var isPopEnabled: Bool = true {
            didSet { applyContentPopGesture() }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.delegate = self
            navigationController?.interactivePopGestureRecognizer?.isEnabled = true
            applyContentPopGesture()
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            /// Don't leave the full-screen swipe disabled for other screens.
            navigationController?.interactiveContentPopGestureRecognizer?.isEnabled = true
        }

        /// iOS 26 also pops with a swipe from anywhere on the content.
        private func applyContentPopGesture() {
            navigationController?.interactiveContentPopGestureRecognizer?.isEnabled = isPopEnabled
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            return isPopEnabled && (navigationController?.viewControllers.count ?? 0) > 1
        }
        
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            return true
        }
    }
}

extension View {
    func enableInteractivePopGesture(_ isEnabled: Bool = true) -> some View {
        background(EnableInteractivePopGesture(isEnabled: isEnabled))
    }
}

///
///
///

struct StrokeModifier: ViewModifier {
    var strokeSize: CGFloat = 1
    var strokeColor: Color = .blue

    func body(content: Content) -> some View {
        content
            .padding(strokeSize)
            .background(
                Rectangle()
                    .foregroundStyle(strokeColor)
                    .mask(outline(context: content))
            )
    }

    private func outline(context: Content) -> some View {
        Canvas { context, size in
            context.addFilter(.alphaThreshold(min: 0.01))
            context.drawLayer { layer in
                if let text = context.resolveSymbol(id: UUID()) {
                    layer.draw(text, at: CGPoint(x: size.width / 2, y: size.height / 2))
                }
            }
        } symbols: {
            context.tag(UUID()).blur(radius: strokeSize)
        }
    }
}

extension View {
    func customStroke(color: Color, width: CGFloat) -> some View {
        self.modifier(StrokeModifier(strokeSize: width, strokeColor: color))
    }
}
