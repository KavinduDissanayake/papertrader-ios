//
//  TradeFilledView.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Confirmation shown after a fill.
//

import SwiftUI
import Domain
import DesignSystem

struct TradeFilledView: View {
    let trade: Trade
    let onDone: () -> Void
    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.priceUp)
                .accessibilityHidden(true)
            Text(trade.side == .buy ? "trade_bought_amount \(btc.btc(trade.btcAmount))" : "trade_sold_amount \(btc.btc(trade.btcAmount))")
                .textStyle(.title)
            Text("trade_filled_detail \(usd.usd(trade.usdAmount)) \(usd.usd(trade.price))")
                .textStyle(.body)
            Spacer()
            Button("common_done", action: onDone)
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

#Preview { TradeFilledView(trade: .sample(.buy)) {}.padding() }
