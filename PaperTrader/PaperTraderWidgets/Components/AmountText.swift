//
//  AmountText.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  A USD amount in the mono price font. It shrinks instead of truncating
//  at large Dynamic Type sizes, and digits roll when the value changes.
//

import SwiftUI
import DesignSystem

struct AmountText: View {
    /// `nil` shows a dash: the value is not known yet.
    let value: Decimal?
    var font: Font = .priceBody
    /// Secondary colour, for a price that is out of date.
    var isDimmed = false
    private let usd = PriceFormatter()

    var body: some View {
        Text(value.map(usd.usd) ?? "—")
            .font(font)
            .monospacedDigit()
            .contentTransition(.numericText())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(isDimmed ? .secondary : .primary)
    }
}

#Preview("Light") {
    VStack {
        AmountText(value: 97_412.5, font: .priceHero)
        AmountText(value: 97_412.5, isDimmed: true)
        AmountText(value: nil)
    }
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    AmountText(value: 97_412.5, font: .priceHero).preferredColorScheme(.dark)
}
