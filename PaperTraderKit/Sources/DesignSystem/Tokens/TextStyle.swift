//
//  TextStyle.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One modifier for typography: `.textStyle(.priceHero)`.
//
//  A style bundles the font AND the details that should always travel with
//  it (monospaced digits, colour, line limit), so views can't forget them:
//
//      Text("$97,412.50").textStyle(.priceHero)
//      Text("Last close").textStyle(.caption)
//

import SwiftUI

/// Every text style in the app.
public enum AppTextStyle: CaseIterable, Sendable {
    // Prices — JetBrains Mono
    case priceHero, priceBody, priceCaption
    // UI — Inter
    case title, body, label, caption

    var font: Font {
        switch self {
        case .priceHero:    .priceHero
        case .priceBody:    .priceBody
        case .priceCaption: .priceCaption
        case .title:        .titleText
        case .body:         .bodyText
        case .label:        .labelText
        case .caption:      .captionLabel
        }
    }

    /// Captions are secondary by default; everything else uses the primary colour.
    var color: Color {
        self == .caption ? .secondary : .primary
    }

    /// Prices never wrap — a split number is unreadable.
    var isPrice: Bool {
        switch self {
        case .priceHero, .priceBody, .priceCaption: true
        default: false
        }
    }
}

struct TextStyleModifier: ViewModifier {
    let style: AppTextStyle

    func body(content: Content) -> some View {
        content
            .font(style.font)
            .foregroundStyle(style.color)
            .lineLimit(style.isPrice ? 1 : nil)
            .minimumScaleFactor(style.isPrice ? 0.6 : 1)   // shrink big prices instead of truncating
    }
}

public extension View {
    /// Applies a design-system text style: font, colour and price rules together.
    func textStyle(_ style: AppTextStyle) -> some View {
        modifier(TextStyleModifier(style: style))
    }
}

#Preview("All text styles") {
    // `let _ =` on purpose: `_ =` inside #Preview crashes the Swift compiler.
    // swiftlint:disable:next redundant_discardable_let
    let _ = FontRegistry.registerAll()
    VStack(alignment: .leading, spacing: Spacing.sm) {
        Text("$97,412.50").textStyle(.priceHero)
        Text("$1,234.56").textStyle(.priceBody)
        Text("0.00123456 BTC").textStyle(.priceCaption)
        Text("Portfolio").textStyle(.title)
        Text("Your paper-trading balance").textStyle(.body)
        Text("Buy BTC").textStyle(.label)
        Text("Live · 12:53:04").textStyle(.caption)
    }
    .padding()
}
