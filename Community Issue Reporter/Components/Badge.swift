//
//  Badge.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 23/4/26.
//

import SwiftUI

struct Badge {
    let color: Color
    let title: String
    let icon: String
}

enum BadgeStates: String {
    case disabled
    case enabled
}

struct CustomBadgeView: View {
    @Environment(\.colorScheme) var colorScheme
    var badge: Badge
    var state: BadgeStates = .enabled
    var body: some View {
        
        HStack(spacing: 4) {
            Image(systemName: badge.icon)
                .foregroundStyle(Color.theme.inputText)

            /// Do not use fixedSize here: long titles (e.g. "Contraventions")
            /// would force the parent card to grow wider than the screen.
            Text(badge.title)
                .font(.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .truncationMode(.tail)
                .foregroundStyle(Color.theme.inputText)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 24)
        .foregroundStyle(Color.clear)
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            Capsule()
                .fill(Color.theme.cardBackground)
                .glassEffect(in: .capsule)
        )
        .overlay {
            Capsule()
                .stroke(badge.color.opacity(0.7), lineWidth: 1)
        }
        
    }
}


#Preview {
    HStack {
        CustomBadgeView(badge: Badge(color: .orange, title: "users", icon: "person.fill"))
        CustomBadgeView(badge: Badge(color: .orange, title: "building", icon: "building"))
    }
}
