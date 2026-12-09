//
//  ChangeBadge.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Small pill showing a signed change, e.g. "+1.23%" or "-$35.10".
//

import SwiftUI

public struct ChangeBadge: View {

    private let text: String
    private let isPositive: Bool

    /// Percent change as a fraction (0.0123 = +1.23%).
    public init(percent: Decimal) {
        self.text = PriceFormatter().percent(percent)
        self.isPositive = percent >= 0
    }

    /// Absolute USD change.
    public init(usd: Decimal) {
        self.text = PriceFormatter().signedUSD(usd)
        self.isPositive = usd >= 0
    }

    public var body: some View {
        Text(text)
            .font(.captionLabel.monospacedDigit())
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background((isPositive ? Color.priceUp : Color.priceDown).opacity(0.15), in: Capsule())
            .foregroundStyle(isPositive ? Color.priceUp : Color.priceDown)
            .accessibilityLabel(text)
    }
}

#Preview("Badges") {
    HStack(spacing: Spacing.sm) {
        ChangeBadge(percent: 0.0123)
        ChangeBadge(percent: -0.0456)
        ChangeBadge(usd: 120)
        ChangeBadge(usd: -35.1)
    }
    .padding()
}
