//
//  CandleTooltip.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Time and open/high/low/close of the touched candle.
//

import SwiftUI
import Domain
import DesignSystem

struct CandleTooltip: View {
    let candle: Candle
    private let formatter = PriceFormatter()

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(candle.openTime.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: Spacing.sm, verticalSpacing: 2) {
                row("candle_open_short", candle.open)
                row("candle_high_short", candle.high)
                row("candle_low_short", candle.low)
                row("candle_close_short", candle.close)
            }
        }
        .foregroundStyle(.primary)
        .padding(Spacing.sm)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: Radius.control))
        .overlay { RoundedRectangle(cornerRadius: Radius.control).stroke(Color.secondary.opacity(0.3)) }
        .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
        .accessibilityElement(children: .combine)
    }

    private func row(_ label: LocalizedStringKey, _ value: Decimal) -> some View {
        GridRow {
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            Text(formatter.usd(value)).font(.priceCaption)
        }
    }
}

#Preview { CandleTooltip(candle: .sample(close: 97_412.5)).padding() }
