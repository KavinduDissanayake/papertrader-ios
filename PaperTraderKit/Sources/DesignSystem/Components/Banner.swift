//
//  Banner.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  In-app notification card: icon, title and an optional message.
//  Shown at the top of the screen by `BannerCenter` + `.bannerHost(_:)`.
//

import SwiftUI

public struct Banner: View {

    public enum Style: Sendable {
        case success, warning, info

        var systemImage: String {
            switch self {
            case .success: "checkmark.circle.fill"
            case .warning: "exclamationmark.triangle.fill"
            case .info:    "info.circle.fill"
            }
        }

        var tint: Color {
            switch self {
            case .success: .priceUp
            case .warning: .orange   // same warning hue as ConnectionStatusPill and ErrorBanner
            case .info:    .accent
            }
        }
    }

    private let style: Style
    private let title: String
    private let message: String?

    public init(style: Style, title: String, message: String? = nil) {
        self.style = style
        self.title = title
        self.message = message
    }

    public var body: some View {
        HStack(spacing: Spacing.sm + Spacing.xs) {
            Image(systemName: style.systemImage)
                .font(.title2)
                .foregroundStyle(style.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xs / 2) {
                Text(title).textStyle(.label)
                if let message {
                    Text(message).font(.captionLabel).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.md + Spacing.xs)   // same 20 pt inset as grouped cards
        .padding(.vertical, Spacing.sm + Spacing.xs)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.groupedCard))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.groupedCard).strokeBorder(style.tint.opacity(0.25))
        }
        // Soft lift so the banner reads as floating above the screen, not part of it.
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Styles") {
    VStack(spacing: Spacing.md) {
        Banner(style: .success, title: "Bought 0.0123 BTC")
        Banner(style: .warning, title: "Connection lost", message: "Prices will update when you're back online.")
        Banner(style: .info, title: "Back online")
    }
    .padding(Spacing.md)
    .frame(maxHeight: .infinity)
    .background(Color.groupedBackground)
}
