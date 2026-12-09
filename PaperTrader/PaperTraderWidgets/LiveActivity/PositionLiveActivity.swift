//
//  PositionLiveActivity.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  BTC price and position value on the Lock Screen and in the Dynamic Island.
//

import ActivityKit
import WidgetKit
import SwiftUI
import Domain
import DesignSystem

struct PositionLiveActivity: Widget {

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PositionActivityAttributes.self) { context in
            PositionLockScreenView(state: context.state, isStale: context.isStale)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PairLabel()
                        .padding(.leading, Spacing.xs)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    AmountText(value: context.state.price, isDimmed: context.isStale)
                        .padding(.trailing, Spacing.xs)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    // Position on the left, P&L on the right: one row reads at a glance and stays clear of the corners.
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text("widget_position")
                                .font(.captionLabel)
                                .foregroundStyle(.secondary)
                            AmountText(value: context.state.positionValue)
                        }
                        Spacer(minLength: Spacing.sm)
                        VStack(alignment: .trailing, spacing: Spacing.xs) {
                            if context.isStale { StalePriceLabel(since: context.state.updatedAt) }
                            if let amount = context.state.profitLoss, let fraction = context.state.profitLossFraction {
                                ProfitLossRow(amount: amount, fraction: fraction)
                            }
                        }
                    }
                    .padding(.horizontal, Spacing.xs)
                    .padding(.top, Spacing.xs)
                }
            } compactLeading: {
                Image(systemName: "bitcoinsign.circle.fill")
                    .foregroundStyle(Color.accent)
                    .accessibilityLabel("widget_pair")
            } compactTrailing: {
                AmountText(value: context.state.price, font: .priceCaption, isDimmed: context.isStale)
            } minimal: {
                let isUp = (context.state.profitLoss ?? 0) >= 0
                Image(systemName: "bitcoinsign.circle.fill")
                    .foregroundStyle(isUp ? Color.priceUp : Color.priceDown)
                    .accessibilityLabel(isUp ? "widget_minimal_up_accessibility" : "widget_minimal_down_accessibility")
            }
            .keylineTint(Color.accent)
        }
    }
}

#Preview("Lock Screen", as: .content, using: PositionActivityAttributes()) {
    PositionLiveActivity()
} contentStates: {
    PortfolioSnapshot.sampleProfit
    PortfolioSnapshot.sampleLoss
}

#Preview("Island compact", as: .dynamicIsland(.compact), using: PositionActivityAttributes()) {
    PositionLiveActivity()
} contentStates: {
    PortfolioSnapshot.sampleProfit
    PortfolioSnapshot.sampleLoss
}

#Preview("Island expanded", as: .dynamicIsland(.expanded), using: PositionActivityAttributes()) {
    PositionLiveActivity()
} contentStates: {
    PortfolioSnapshot.sampleProfit
    PortfolioSnapshot.sampleLoss
}

#Preview("Island minimal", as: .dynamicIsland(.minimal), using: PositionActivityAttributes()) {
    PositionLiveActivity()
} contentStates: {
    PortfolioSnapshot.sampleProfit
    PortfolioSnapshot.sampleLoss
}
