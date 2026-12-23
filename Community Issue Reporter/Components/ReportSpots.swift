//
//  ReportSpots.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 22/12/26.
//

import SwiftUI
import MapKit

/// The pins of the places that are already reported.
struct ReportSpotPins: MapContent {
    let spots: [ReportSpot]
    var size: CGFloat = 36

    /// Where the tip of the pin is inside the "LocationPin" image.
    private let pinTip = UnitPoint(x: 0.5, y: 0.87)

    var body: some MapContent {
        ForEach(spots) { spot in
            Annotation(
                "Existing report",
                coordinate: spot.coordinate.locationCoordinate,
                anchor: pinTip
            ) {
                Image("LocationPin")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .accessibilityLabel("Existing report")
                    /// The map must still move when the drag starts on a pin
                    .allowsHitTesting(false)
            }
        }
        .annotationTitles(.hidden)
    }
}

/// Tells that the picked place is already reported. It looks like a tip of TipKit, but it
/// isn't one: TipKit limits how often a tip is shown and this one is needed every time.
struct ExistingReportTip: View {
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "mappin.and.ellipse")
                .font(.title)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("There is already a report here")
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text("Check that it isn't the same problem before you continue.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
            .accessibilityIdentifier("ExistingReportTipCloseButton")
        }
        .padding(12)
        .padding(.top, TipBubble.arrowHeight)
        .background(.regularMaterial, in: TipBubble())
        .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
        .frame(maxWidth: 360)
        /// It has to fit under the center of the mini map
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityIdentifier("ExistingReportTip")
    }
}

/// A rounded rectangle with an arrow in the middle of its top edge.
struct TipBubble: Shape {
    static let arrowHeight: CGFloat = 10
    private let arrowWidth: CGFloat = 24

    func path(in rect: CGRect) -> Path {
        var body = rect
        body.origin.y += Self.arrowHeight
        body.size.height -= Self.arrowHeight

        var arrow = Path()
        arrow.move(to: CGPoint(x: rect.midX - arrowWidth / 2, y: body.minY))
        arrow.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
        arrow.addLine(to: CGPoint(x: rect.midX + arrowWidth / 2, y: body.minY))
        arrow.closeSubpath()

        return Path(roundedRect: body, cornerRadius: .themeRadius * 1.5, style: .continuous).union(arrow)
    }
}

extension View {
    /// Shows the tip under the center of the map, and vibrates, when the picked place is
    /// already reported.
    /// - Parameter offset: the distance from the center to the arrow of the tip.
    func existingReportTip(_ controller: ReportSpotsController, offset: CGFloat) -> some View {
        overlay {
            ZStack {
                if controller.isTipVisible {
                    ExistingReportTip(onClose: controller.dismissTip)
                        .padding(.horizontal, 12)
                        .transition(.scale(scale: 0.9, anchor: .top).combined(with: .opacity))
                }
            }
            .animation(.snappy, value: controller.isTipVisible)
            .alignmentGuide(VerticalAlignment.center) { $0[.top] - offset }
        }
        .sensoryFeedback(.warning, trigger: controller.spotInPlace?.id) { _, newSpot in
            newSpot != nil
        }
        .onChange(of: controller.spotInPlace?.id) { _, newSpot in
            if newSpot != nil {
                AccessibilityNotification.Announcement(String(localized: "There is already a report here")).post()
            }
        }
    }
}

#Preview("Existing report tip") {
    ExistingReportTip(onClose: {})
        .padding()
}
