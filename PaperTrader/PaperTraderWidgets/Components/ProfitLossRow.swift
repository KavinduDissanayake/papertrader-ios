//
//  ProfitLossRow.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Signed USD change and percent with a direction arrow, so profit and loss
//  never depend on colour alone. Read out in words for VoiceOver.
//

import SwiftUI
import WidgetKit
import DesignSystem

struct ProfitLossRow: View {
    let amount: Decimal
    /// Change against the starting balance, 0.0125 = +1.25 %.
    let fraction: Decimal
    /// Lock Screen and tinted Home Screen widgets are drawn in one colour: no green or red there.
    @Environment(\.widgetRenderingMode) private var renderingMode
    private let usd = PriceFormatter()

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: amount >= 0 ? "arrow.up.right" : "arrow.down.right")
            Text("widget_pnl_value \(usd.signedUSD(amount)) \(usd.percent(fraction))")
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.priceCaption)
        .foregroundStyle(renderingMode == .fullColor ? AnyShapeStyle(amount >= 0 ? Color.priceUp : Color.priceDown)
                                                     : AnyShapeStyle(.primary))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(amount >= 0 ? "widget_pnl_up_accessibility \(usd.usd(abs(amount)))"
                                         : "widget_pnl_down_accessibility \(usd.usd(abs(amount)))")
    }
}

#Preview("Profit, light") { ProfitLossRow(amount: 1_234.4, fraction: 0.1234).preferredColorScheme(.light) }
#Preview("Loss, dark") { ProfitLossRow(amount: -440, fraction: -0.044).preferredColorScheme(.dark) }
