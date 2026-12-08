//
//  TradeRow.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One executed trade: side, time, BTC amount and USD at price.
//

import SwiftUI
import Domain
import DesignSystem

struct TradeRow: View {
    let trade: Trade
    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: trade.side == .buy ? "arrow.down.left.circle.fill" : "arrow.up.right.circle.fill")
                .font(.title2)
                .foregroundStyle(trade.side == .buy ? Color.priceUp : Color.priceDown)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(trade.side == .buy ? "history_side_buy" : "history_side_sell")
                    .foregroundStyle(trade.side == .buy ? Color.priceUp : Color.priceDown)
                    .font(.headline)
                Text(trade.executedAt, format: .dateTime.hour().minute().second())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(btc.btc(trade.btcAmount)).font(.priceBody)
                Text("\(usd.usd(trade.usdAmount)) @ \(usd.usd(trade.price))")
                    .font(.priceCaption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    List {
        TradeRow(trade: .sample(.sell))
        TradeRow(trade: .sample(.buy))
    }
}
