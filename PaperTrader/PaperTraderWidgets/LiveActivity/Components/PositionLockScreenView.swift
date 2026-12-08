//
//  PositionLockScreenView.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live Activity on the Lock Screen and as a banner: live price on the left,
//  position value and P&L on the right. The background is left to the system
//  so it follows light and dark mode by itself.
//

import SwiftUI
import Domain
import DesignSystem

struct PositionLockScreenView: View {
    let state: PortfolioSnapshot
    /// The system's verdict that the content is past its stale date.
    let isStale: Bool

    var body: some View {
        HStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                PairLabel()
                AmountText(value: state.price, font: .priceHero, isDimmed: isStale)
                if isStale { StalePriceLabel(since: state.updatedAt) }
            }
            Spacer(minLength: Spacing.sm)
            PositionSummary(state: state)
        }
        .padding(Spacing.md)
    }
}

#Preview("Profit, light") { PositionLockScreenView(state: .sampleProfit, isStale: false).preferredColorScheme(.light) }
#Preview("Loss, dark") { PositionLockScreenView(state: .sampleLoss, isStale: false).preferredColorScheme(.dark) }
#Preview("Stale, light") { PositionLockScreenView(state: .sampleProfit, isStale: true).preferredColorScheme(.light) }
#Preview("Stale, dark") { PositionLockScreenView(state: .sampleLoss, isStale: true).preferredColorScheme(.dark) }
