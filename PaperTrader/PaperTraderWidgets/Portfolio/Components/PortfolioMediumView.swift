//
//  PortfolioMediumView.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Medium Home Screen widget: total value and P&L on the left, BTC price on the right.
//

import SwiftUI
import Domain
import DesignSystem

struct PortfolioMediumView: View {
    let snapshot: PortfolioSnapshot

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            TotalValueSummary(snapshot: snapshot, font: .priceHero)
            Spacer(minLength: Spacing.sm)
            VStack(alignment: .trailing, spacing: Spacing.xs) {
                PairLabel()
                AmountText(value: snapshot.price)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Profit, light") { PortfolioMediumView(snapshot: .sampleProfit).padding().preferredColorScheme(.light) }
#Preview("Loss, dark") { PortfolioMediumView(snapshot: .sampleLoss).padding().preferredColorScheme(.dark) }
