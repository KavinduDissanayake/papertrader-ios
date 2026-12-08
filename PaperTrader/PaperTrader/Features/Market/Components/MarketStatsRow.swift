//
//  MarketStatsRow.swift
//  PaperTrader
//
//  High, low and volume of the candles on the chart, under the price.
//

import SwiftUI
import DesignSystem

struct MarketStatsRow: View {
    let high: Decimal
    let low: Decimal
    let volume: Decimal

    private let usd = PriceFormatter()

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            stat("market_stat_high", value: usd.usd(high))
            stat("market_stat_low", value: usd.usd(low))
            stat("market_stat_volume", value: volumeText)
        }
    }

    /// "1.2K BTC": compact, because summed volume can run to many digits.
    private var volumeText: String {
        let amount = volume.formatted(.number.notation(.compactName).precision(.fractionLength(0...1)))
        return String(localized: "market_volume_value \(amount)")
    }

    private func stat(_ title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(.captionLabel)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.priceCaption)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    MarketStatsRow(high: 48_052.11, low: 46_987.40, volume: 1_234.5678)
        .groupedCard()
        .padding()
        .background(Color.groupedBackground)
}
