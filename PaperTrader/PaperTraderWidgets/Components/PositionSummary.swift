//
//  PositionSummary.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  "Position" caption above the position value, then the profit and loss row.
//

import SwiftUI
import Domain
import DesignSystem

struct PositionSummary: View {
    let state: PortfolioSnapshot
    var alignment: HorizontalAlignment = .trailing

    var body: some View {
        VStack(alignment: alignment, spacing: Spacing.xs) {
            Text("widget_position")
                .font(.captionLabel)
                .foregroundStyle(.secondary)
            AmountText(value: state.positionValue)
            if let amount = state.profitLoss, let fraction = state.profitLossFraction {
                ProfitLossRow(amount: amount, fraction: fraction)
            }
        }
    }
}

#Preview("Profit, light") { PositionSummary(state: .sampleProfit).preferredColorScheme(.light) }
#Preview("Loss, dark") { PositionSummary(state: .sampleLoss).preferredColorScheme(.dark) }
