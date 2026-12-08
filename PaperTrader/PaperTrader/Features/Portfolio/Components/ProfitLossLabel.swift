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
    private let usd = PriceFormatter()

    var body: some View {
        Text(usd.signedUSD(amount))
            .font(.priceBody)
            .foregroundStyle(amount >= 0 ? Color.priceUp : Color.priceDown)
            .accessibilityLabel("Profit and loss \(amount >= 0 ? "up" : "down") \(usd.usd(abs(amount)))")
    }
}

#Preview("Profit") { ProfitLossLabel(amount: 1_250.4) }
#Preview("Loss") { ProfitLossLabel(amount: -7.96) }
