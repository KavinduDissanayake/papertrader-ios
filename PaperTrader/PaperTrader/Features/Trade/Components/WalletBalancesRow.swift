//
//  WalletBalancesRow.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  USD and BTC available, with a spinner while the wallet loads.
//

import SwiftUI
import Domain
import DesignSystem

struct WalletBalancesRow: View {
    let wallet: Wallet?
    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    var body: some View {
        HStack {
            if let wallet {
                Label(usd.usd(wallet.usd), systemImage: "dollarsign.circle")
                Spacer()
                Label(btc.btc(wallet.btc), systemImage: "bitcoinsign.circle")
            } else {
                ProgressView()
            }
        }
        .font(.priceCaption)
        .foregroundStyle(.secondary)
    }
}

#Preview("Loaded") { WalletBalancesRow(wallet: Wallet(usd: 7_500, btc: 0.0256)).padding() }
#Preview("Loading") { WalletBalancesRow(wallet: nil).padding() }
