//
//  PriceChangeLabel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Change of the live price since the first candle on the chart, under the hero price.
//

import SwiftUI
import DesignSystem

struct PriceChangeLabel: View {
    let amount: Decimal
    /// Change against the first candle's open, 0.0125 = +1.25 %.
    let fraction: Decimal
    private let usd = PriceFormatter()

    var body: some View {
        Label {
            Text("market_change_value \(usd.signedUSD(amount)) \(usd.percent(fraction))")
                .monospacedDigit()
        } icon: {
            Image(systemName: amount >= 0 ? "arrow.up.right" : "arrow.down.right")
        }
        .font(.priceBody)
        .foregroundStyle(amount >= 0 ? Color.priceUp : Color.priceDown)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(amount >= 0 ? "market_change_up_accessibility \(usd.usd(abs(amount)))"
                                         : "market_change_down_accessibility \(usd.usd(abs(amount)))")
    }
}

#Preview("Up") { PriceChangeLabel(amount: 412.2, fraction: 0.0087) }
#Preview("Down") { PriceChangeLabel(amount: -96.5, fraction: -0.002) }
