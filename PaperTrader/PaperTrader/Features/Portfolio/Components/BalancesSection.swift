//
//  BalancesSection.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  USD, BTC and the live BTC price as list rows.
//

import SwiftUI
import Domain
import DesignSystem

struct BalancesSection: View {
    let wallet: Wallet?
    let price: Decimal?
    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    var body: some View {
        Section("Balances") {
            LabeledContent("USD", value: wallet.map { usd.usd($0.usd) } ?? "—")
            LabeledContent("BTC", value: wallet.map { btc.btc($0.btc) } ?? "—")
            LabeledContent("BTC price", value: price.map(usd.usd) ?? "Waiting for price")
        }
    }
}

#Preview {
    List { BalancesSection(wallet: Wallet(usd: 8_746.04, btc: 0.0262), price: 97_412.5) }
}
