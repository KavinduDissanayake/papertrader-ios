//
//  PortfolioAccessoryView.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Lock Screen rectangular widget. The system draws it in one colour, so it
//  sets none: the total value is the accent, the arrow carries the direction.
//

import SwiftUI
import WidgetKit
import Domain
import DesignSystem

struct PortfolioAccessoryView: View {
    let snapshot: PortfolioSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AmountText(value: snapshot.totalValue)
                .widgetAccentable()
            if let amount = snapshot.profitLoss, let fraction = snapshot.profitLossFraction {
                ProfitLossRow(amount: amount, fraction: fraction)
            }
            HStack(spacing: Spacing.xs) {
                Image(systemName: "bitcoinsign.circle.fill")
                    .accessibilityLabel("widget_pair")
                AmountText(value: snapshot.price, font: .priceCaption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") { PortfolioAccessoryView(snapshot: .sampleProfit).padding().preferredColorScheme(.light) }
#Preview("Dark") { PortfolioAccessoryView(snapshot: .sampleLoss).padding().preferredColorScheme(.dark) }
