//
//  TotalValueSummary.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  "Total value" caption above the wallet value, then the profit and loss row.
//

import SwiftUI
import Domain
import DesignSystem

struct TotalValueSummary: View {
    let snapshot: PortfolioSnapshot
    var font: Font = .priceBody

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("widget_total_value")
                .font(.captionLabel)
                .foregroundStyle(.secondary)
            AmountText(value: snapshot.totalValue, font: font)
            if let amount = snapshot.profitLoss, let fraction = snapshot.profitLossFraction {
                ProfitLossRow(amount: amount, fraction: fraction)
            }
        }
    }
}

#Preview("Profit, light") { TotalValueSummary(snapshot: .sampleProfit, font: .priceHero).preferredColorScheme(.light) }
#Preview("Loss, dark") { TotalValueSummary(snapshot: .sampleLoss).preferredColorScheme(.dark) }
