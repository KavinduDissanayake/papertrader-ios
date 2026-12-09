//
//  PriceLabel.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live price text. Digits roll up or down with the change (numeric content
//  transition) and a soft green/red wash flashes behind the number on every
//  tick. Pure presentation: it receives the price and the direction.
//  Reduce Motion: digits cross-fade instead of rolling; the colour flash stays.
//

import SwiftUI

public struct PriceLabel: View {

    public enum Direction: Sendable { case up, down, flat }

    private let price: Decimal
    private let direction: Direction
    private let font: Font
    private let formatter = PriceFormatter()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(price: Decimal, direction: Direction = .flat, font: Font = .priceHero) {
        self.price = price
        self.direction = direction
        self.font = font
    }

    public var body: some View {
        Text(formatter.usd(price))
            .font(font)
            .foregroundStyle(tint)
            // `value:` lets the roll go up for a rise and down for a fall.
            .contentTransition(reduceMotion ? .opacity : .numericText(value: price.doubleValue))
            .animation(.snappy(duration: 0.3), value: price)
            .background { flash }
            .accessibilityLabel(String(localized: "price_accessibility \(formatter.usd(price))", bundle: .module))
    }

    /// Quick wash in the direction colour, retriggered by every price change (not on first appear).
    private var flash: some View {
        RoundedRectangle(cornerRadius: Radius.control)
            .fill(direction == .flat ? Color.clear : tint)
            .padding(-Spacing.xs)
            .keyframeAnimator(initialValue: 0.0, trigger: price) { view, opacity in
                view.opacity(opacity)
            } keyframes: { _ in
                CubicKeyframe(0.1, duration: 0.08)
                CubicKeyframe(0, duration: 0.6)
            }
            .accessibilityHidden(true)
    }

    private var tint: Color {
        switch direction {
        case .up:   return .priceUp
        case .down: return .priceDown
        case .flat: return .primary
        }
    }
}

#Preview("Directions") {
    VStack(alignment: .leading, spacing: Spacing.md) {
        PriceLabel(price: 97_412.5, direction: .up)
        PriceLabel(price: 97_380.0, direction: .down)
        PriceLabel(price: 97_400.0, direction: .flat)
        PriceLabel(price: 1_234.56, font: .priceBody)
    }
    .padding()
}
