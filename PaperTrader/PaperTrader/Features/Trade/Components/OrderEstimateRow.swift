//
//  OrderEstimateRow.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  "≈ other side of the order @ live price".
//

import SwiftUI
import DesignSystem

struct OrderEstimateRow: View {
    let estimate: Decimal?
    /// True when the amount is in USD, so the estimate is BTC.
    let isUSDAmount: Bool
    let price: Decimal?
    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    var body: some View {
        HStack {
            Text(verbatim: "≈").foregroundStyle(.secondary)
            if let estimate {
                Text(isUSDAmount ? btc.btc(estimate) : usd.usd(estimate))
            } else {
                Text(verbatim: "—")
            }
            Spacer()
            if let price {
                Text("trade_estimate_at_price \(usd.usd(price))").foregroundStyle(.secondary)
            }
        }
        .font(.priceBody)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Estimate") { OrderEstimateRow(estimate: 0.02566, isUSDAmount: true, price: 97_412.5).padding() }
#Preview("Empty") { OrderEstimateRow(estimate: nil, isUSDAmount: true, price: nil).padding() }
