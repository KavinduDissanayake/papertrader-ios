//
//  TradeButtonBar.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Buy / Sell bar pinned above the tab bar.
//

import SwiftUI
import Domain
import DesignSystem

struct TradeButtonBar: View {
    let isEnabled: Bool
    let onTrade: (OrderSide) -> Void

    var body: some View {
        VStack(spacing: Spacing.sm) {
            if !isEnabled {
                // Says why the buttons are off, instead of leaving two grey slabs.
                Label("market_waiting_for_price", systemImage: "clock")
                    .font(.captionLabel)
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
            HStack(spacing: Spacing.md) {
                button(.buy, title: "trade_buy_button", tint: .priceUp)
                button(.sell, title: "trade_sell_button", tint: .priceDown)
            }
            .disabled(!isEnabled)
        }
        .animation(.default, value: isEnabled)
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.sm)
        .padding(.bottom, Spacing.md)   // breathing room above the floating tab bar
    }

    private func button(_ side: OrderSide, title: LocalizedStringKey, tint: Color) -> some View {
        Button { onTrade(side) } label: {
            Text(title).frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(tint)
    }
}

#Preview("Enabled") { TradeButtonBar(isEnabled: true) { _ in } }
#Preview("Disabled") { TradeButtonBar(isEnabled: false) { _ in } }
