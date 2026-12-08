//
//  Colors.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Semantic colour tokens backed by `Resources/Colors.xcassets`.
//  The asset catalog holds the actual values (with light AND dark variants,
//  editable visually in Xcode); this file only gives them meaningful names.
//  Views never use raw `Color.green` — they use `.priceUp`, so the palette
//  changes in one place and the app, widget and Live Activity stay in sync.
//

import SwiftUI

/// Every colour in `Colors.xcassets`. The asset names exist as strings in
/// exactly ONE place — here — so a typo can't hide in a view, and adding a
/// colour means one new case plus one colour set.
///
/// Why not Xcode's generated asset symbols (`Color(.priceUp)`)? For a Swift
/// package they are generated `internal`, so the app and widget could not see
/// them, and they would clash with these public token names.
enum ColorAsset: String, CaseIterable {
    case priceUp     = "PriceUp"
    case priceDown   = "PriceDown"
    case surface     = "Surface"
    case accentBrand = "AccentBrand"

    var color: Color { Color(rawValue, bundle: .module) }
}

public extension Color {
    /// Bullish / gain.
    static let priceUp = ColorAsset.priceUp.color
    /// Bearish / loss.
    static let priceDown = ColorAsset.priceDown.color
    /// Neutral text for secondary values.
    static let priceNeutral = Color.secondary
    /// Card / panel background.
    static let surface = ColorAsset.surface.color
    /// Brand accent for primary actions.
    static let accent = ColorAsset.accentBrand.color
}
