//
//  MarketHeader.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live price with its direction colour, plus the connection pill.
//

import SwiftUI
import Domain
import DesignSystem

struct MarketHeader: View {
    let price: Decimal?
    let direction: PriceLabel.Direction
    let connection: ConnectionState
    let isStale: Bool
    /// Open of the first candle on the chart; the change line is measured from it.
    var rangeOpen: Decimal?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                if let price {
                    PriceLabel(price: price, direction: direction)
                } else {
                    Text(verbatim: "—").textStyle(.priceHero).redacted(reason: .placeholder)
                }
                Spacer()
                ConnectionStatusPill(connection: connection, isStale: isStale)
            }
            if let price, let rangeOpen, rangeOpen != 0 {
                PriceChangeLabel(amount: price - rangeOpen, fraction: (price - rangeOpen) / rangeOpen)
            }
        }
    }
}

#Preview("Live") {
    MarketHeader(price: 97_412.5, direction: .up, connection: .connected, isStale: false).padding()
}

#Preview("Loading, offline") {
    MarketHeader(price: nil, direction: .flat, connection: .offline, isStale: true).padding()
}
