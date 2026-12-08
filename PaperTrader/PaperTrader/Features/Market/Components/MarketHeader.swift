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

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            if let price {
                PriceLabel(price: price, direction: direction)
            } else {
                Text(verbatim: "—").textStyle(.priceHero).redacted(reason: .placeholder)
            }
            Spacer()
            ConnectionStatusPill(connection: connection, isStale: isStale)
        }
    }
}

#Preview("Live") {
    MarketHeader(price: 97_412.5, direction: .up, connection: .connected, isStale: false).padding()
}

#Preview("Loading, offline") {
    MarketHeader(price: nil, direction: .flat, connection: .offline, isStale: true).padding()
}
