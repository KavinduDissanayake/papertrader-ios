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

public extension Color {
    /// Bullish / gain.
    static let priceUp = Color("PriceUp", bundle: .module)
    /// Bearish / loss.
    static let priceDown = Color("PriceDown", bundle: .module)
    /// Neutral text for secondary values.
    static let priceNeutral = Color.secondary
    /// Card / panel background.
    static let surface = Color("Surface", bundle: .module)
    /// Brand accent for primary actions.
    static let accent = Color("AccentBrand", bundle: .module)
}

public extension ShapeStyle where Self == Color {
    static var priceUp: Color { .priceUp }
    static var priceDown: Color { .priceDown }
}
