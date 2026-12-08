//
//  MarketView.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Market tab: live BTC price, connection status, interval picker and a
//  candlestick chart.
//

import SwiftUI
import Charts
import Domain
import DesignSystem

struct MarketView: View {

    @State private var viewModel: MarketViewModel
    /// Same threshold as `FreshPriceRule`: older than this, the pill says "Price stale".
    private let staleAfter: TimeInterval = 5

    init(viewModel: MarketViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.md) {
                header
                Picker("Interval", selection: $viewModel.interval) {
                    ForEach(CandleInterval.allCases) { Text($0.displayName).tag($0) }
                }
                .pickerStyle(.segmented)

                if let error = viewModel.error(for: .loadCandles) {
                    ErrorBanner(message: error.localizedDescription, retry: viewModel.retry)
                }
                chart
            }
            .padding(Spacing.md)
        }
        .navigationTitle("BTC / USD")
        .task { if viewModel.candles.isEmpty { viewModel.start() } }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            if let price = viewModel.displayPrice {
                PriceLabel(price: price, direction: labelDirection)
            } else {
                Text("—").textStyle(.priceHero).redacted(reason: .placeholder)
            }
            Spacer()
            // Re-evaluated every second so the pill turns "stale" even when no message arrives.
            TimelineView(.periodic(from: .now, by: 1)) { context in
                ConnectionStatusPill(connection: viewModel.connection,
                                     isStale: isStale(at: context.date))
            }
        }
    }

    @ViewBuilder
    private var chart: some View {
        if viewModel.candles.isEmpty {
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 280)
                .opacity(viewModel.isLoading(for: .loadCandles) ? 1 : 0)
        } else {
            CandlestickChart(candles: viewModel.candles)
                .frame(minHeight: 280)
        }
    }

    private var labelDirection: PriceLabel.Direction {
        switch viewModel.direction {
        case .up: .up
        case .down: .down
        case .flat: .flat
        }
    }

    private func isStale(at now: Date) -> Bool {
        guard let tick = viewModel.lastTick else { return true }
        return tick.age(now: now) > staleAfter
    }
}

/// Wick (high–low) plus body (open–close) per candle, green when it closed up.
private struct CandlestickChart: View {
    let candles: [Candle]

    var body: some View {
        Chart(candles) { candle in
            let color: Color = candle.isBullish ? .priceUp : .priceDown
            RuleMark(x: .value("Time", candle.openTime),
                     yStart: .value("Low", candle.low.double),
                     yEnd: .value("High", candle.high.double))
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 1))
            RectangleMark(x: .value("Time", candle.openTime),
                          yStart: .value("Open", candle.open.double),
                          yEnd: .value("Close", candle.close.double),
                          width: .ratio(0.6))
                .foregroundStyle(color)
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxis { AxisMarks(position: .trailing) }
        .accessibilityLabel("Price chart, \(candles.count) candles")
    }
}

private extension Decimal {
    var double: Double { NSDecimalNumber(decimal: self).doubleValue }
}

#Preview {
    let container = AppContainer.preview
    NavigationStack {
        MarketView(viewModel: MarketViewModel(candles: container.candles,
                                              events: container.marketEvents(interval:)))
    }
    .withPreviewDependencies()
}
