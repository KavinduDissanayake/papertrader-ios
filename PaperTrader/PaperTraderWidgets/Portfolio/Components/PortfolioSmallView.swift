//
//  PortfolioSmallView.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Small Home Screen widget: total value and P&L on top, BTC price below.
//

import SwiftUI
import Domain
import DesignSystem

struct PortfolioSmallView: View {
    let snapshot: PortfolioSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            TotalValueSummary(snapshot: snapshot)
            Spacer(minLength: Spacing.xs)
            PairLabel()
            AmountText(value: snapshot.price, font: .priceCaption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Profit, light") { PortfolioSmallView(snapshot: .sampleProfit).padding().preferredColorScheme(.light) }
#Preview("Loss, dark") { PortfolioSmallView(snapshot: .sampleLoss).padding().preferredColorScheme(.dark) }
