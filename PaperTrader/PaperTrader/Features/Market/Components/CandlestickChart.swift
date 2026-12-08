//
//  CandlestickChart.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Wick (high–low) plus body (open–close) per candle, green when it closed up.
//  Touch and drag shows a tooltip for the nearest candle.
//

import SwiftUI
import Charts
import Domain
import DesignSystem

struct CandlestickChart: View {
    let candles: [Candle]

    @State private var selectedTime: Date?

    var body: some View {
        Chart {
            ForEach(candles) { candle in
                let color: Color = candle.isBullish ? .priceUp : .priceDown
                RuleMark(x: .value("Time", candle.openTime),
                         yStart: .value("Low", candle.low.doubleValue),
                         yEnd: .value("High", candle.high.doubleValue))
                    .foregroundStyle(color)
                    .lineStyle(StrokeStyle(lineWidth: 1))
                RectangleMark(x: .value("Time", candle.openTime),
                              yStart: .value("Open", candle.open.doubleValue),
                              yEnd: .value("Close", candle.close.doubleValue),
                              width: .ratio(0.6))
                    .foregroundStyle(color)
            }
            if let selected {
                RuleMark(x: .value("Selected", selected.openTime))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .annotation(position: .top, spacing: 0,
                                overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        CandleTooltip(candle: selected)
                    }
            }
        }
        .chartXSelection(value: $selectedTime)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxis { AxisMarks(position: .trailing) }
        .accessibilityLabel("market_chart_accessibility \(candles.count)")
    }

    /// Candle closest to the touch point.
    private var selected: Candle? {
        guard let selectedTime else { return nil }
        return candles.min {
            abs($0.openTime.timeIntervalSince(selectedTime)) < abs($1.openTime.timeIntervalSince(selectedTime))
        }
    }
}

#Preview {
    CandlestickChart(candles: (0..<30).map { .sample(minute: $0, close: 97_000 + Decimal($0 * 15 % 200)) })
        .frame(height: 280)
        .padding()
}
