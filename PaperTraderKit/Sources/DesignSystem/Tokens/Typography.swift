//
//  Typography.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Text styles built on two bundled open-source fonts:
//  • Inter          — UI text (labels, titles, buttons)
//  • JetBrains Mono — prices and amounts. Monospaced, so digits keep the same
//                     width and a ticking price never jitters sideways.
//
//  Every style is created with `relativeTo:`, so it still scales with the
//  user's Dynamic Type setting (accessibility), like system fonts do.
//  Call `FontRegistry.registerAll()` once at launch before using these.
//

import SwiftUI

/// Font families shipped in DesignSystem/Resources/Fonts.
enum FontFamily {
    enum Inter: String {
        case regular = "Inter-Regular", medium = "Inter-Medium", semibold = "Inter-SemiBold", bold = "Inter-Bold"
    }
    enum Mono: String {
        case regular = "JetBrainsMono-Regular", medium = "JetBrainsMono-Medium",
             semibold = "JetBrainsMono-SemiBold", bold = "JetBrainsMono-Bold"
    }
}

public extension Font {

    // MARK: - Prices (JetBrains Mono)

    /// Large live price in the market header.
    static let priceHero = Font.custom(FontFamily.Mono.semibold.rawValue, size: 34, relativeTo: .largeTitle)
    /// Prices inside lists and cards.
    static let priceBody = Font.custom(FontFamily.Mono.regular.rawValue, size: 17, relativeTo: .body)
    /// Small prices / amounts (history rows, captions).
    static let priceCaption = Font.custom(FontFamily.Mono.medium.rawValue, size: 13, relativeTo: .caption)

    // MARK: - UI text (Inter)

    /// Screen and section titles.
    static let titleText = Font.custom(FontFamily.Inter.semibold.rawValue, size: 22, relativeTo: .title2)
    /// Default body text.
    static let bodyText = Font.custom(FontFamily.Inter.regular.rawValue, size: 17, relativeTo: .body)
    /// Buttons and emphasised labels.
    static let labelText = Font.custom(FontFamily.Inter.semibold.rawValue, size: 17, relativeTo: .headline)
    /// Small captions (timestamps, labels).
    static let captionLabel = Font.custom(FontFamily.Inter.medium.rawValue, size: 12, relativeTo: .caption)
}
