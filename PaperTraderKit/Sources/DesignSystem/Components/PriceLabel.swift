//
//  PriceLabel.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live price text that briefly tints green/red when the value moves.
//  Pure presentation: it receives the price and the direction.
//

import SwiftUI

public struct PriceLabel: View {

    public enum Direction: Sendable { case up, down, flat }

    private let price: Decimal
    private let direction: Direction
    private let font: Font
    private let formatter = PriceFormatter()

    public init(price: Decimal, direction: Direction = .flat, font: Font = .priceHero) {
        self.price = price
        self.direction = direction
        self.font = font
    }

    public var body: some View {
        Text(formatter.usd(price))
            .font(font)
            .foregroundStyle(tint)
            .contentTransition(.numericText(value: price.doubleValue))
            .animation(.easeOut(duration: 0.25), value: price)
            .accessibilityLabel(String(localized: "price_accessibility \(formatter.usd(price))", bundle: .module))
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
