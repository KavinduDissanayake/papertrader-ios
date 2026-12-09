//
//  ProfitLossLabel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Signed USD change, green up / red down, read out in words for VoiceOver.
//

import SwiftUI
import DesignSystem

struct ProfitLossLabel: View {
    let amount: Decimal
    /// Change against the starting balance, 0.0125 = +1.25 %.
    let fraction: Decimal
    private let usd = PriceFormatter()

    var body: some View {
        Label {
            Text("portfolio_pnl_value \(usd.signedUSD(amount)) \(usd.percent(fraction))")
        } icon: {
            Image(systemName: amount >= 0 ? "arrow.up.right" : "arrow.down.right")
        }
            .font(.priceBody)
            .foregroundStyle(amount >= 0 ? Color.priceUp : Color.priceDown)
            .accessibilityLabel(amount >= 0 ? "portfolio_pnl_up_accessibility \(usd.usd(abs(amount)))"
                                             : "portfolio_pnl_down_accessibility \(usd.usd(abs(amount)))")
    }
}

#Preview("Profit") { ProfitLossLabel(amount: 1_250.4, fraction: 0.125) }
#Preview("Loss") { ProfitLossLabel(amount: -7.96, fraction: -0.0008) }
