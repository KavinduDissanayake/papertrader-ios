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
    @State private var tradeSide: OrderSide?
    /// Same threshold as `FreshPriceRule`: older than this, the pill says "Price stale".
    private let staleAfter: TimeInterval = 5
    /// Builds the sheet's ViewModel; the market screen supplies its own live price.
    private let makeTrade: (OrderSide, @escaping @MainActor () -> Decimal?) -> TradeViewModel

    init(viewModel: MarketViewModel,
         makeTrade: @escaping (OrderSide, @escaping @MainActor () -> Decimal?) -> TradeViewModel) {
        _viewModel = State(initialValue: viewModel)
        self.makeTrade = makeTrade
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
        .safeAreaInset(edge: .bottom) { tradeButtons }
        .navigationTitle("BTC / USD")
        .task { if viewModel.candles.isEmpty { viewModel.start() } }
        .sheet(item: $tradeSide) { side in
            TradeSheet(viewModel: makeTrade(side) { [viewModel] in viewModel.lastTick?.price })
                .presentationDetents([.large])
        }
    }

    /// Disabled unless the feed is live and the price is fresh, so the user
    /// never opens an order that `FreshPriceRule` would refuse.
    private var tradeButtons: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let canTrade = viewModel.connection == .connected && !isStale(at: context.date)
            HStack(spacing: Spacing.md) {
                tradeButton(.buy, title: "Buy", tint: .priceUp)
                tradeButton(.sell, title: "Sell", tint: .priceDown)
            }
            .disabled(!canTrade)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(.bar)
        }
    }

    private func tradeButton(_ side: OrderSide, title: String, tint: Color) -> some View {
        Button { tradeSide = side } label: {
            Text(title).frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .tint(tint)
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
/// Touch and drag shows a tooltip with that candle's time and open/high/low/close.
private struct CandlestickChart: View {
    let candles: [Candle]

    @State private var selectedTime: Date?
    private let formatter = PriceFormatter()

    var body: some View {
        Chart {
            ForEach(candles) { candle in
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
            if let selected {
                RuleMark(x: .value("Selected", selected.openTime))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .annotation(position: .top, spacing: 0,
                                overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        tooltip(for: selected)
                    }
            }
        }
        .chartXSelection(value: $selectedTime)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxis { AxisMarks(position: .trailing) }
        .accessibilityLabel("Price chart, \(candles.count) candles")
    }

    /// Candle closest to the touch point.
    private var selected: Candle? {
        guard let selectedTime else { return nil }
        return candles.min { abs($0.openTime.timeIntervalSince(selectedTime)) < abs($1.openTime.timeIntervalSince(selectedTime)) }
    }

    private func tooltip(for candle: Candle) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(candle.openTime.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: Spacing.sm, verticalSpacing: 2) {
                row("O", candle.open)
                row("H", candle.high)
                row("L", candle.low)
                row("C", candle.close)
            }
        }
        .foregroundStyle(.primary)
        .padding(Spacing.sm)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: Radius.control))
        .overlay { RoundedRectangle(cornerRadius: Radius.control).stroke(Color.secondary.opacity(0.3)) }
        .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
        .accessibilityElement(children: .combine)
    }

    private func row(_ label: String, _ value: Decimal) -> some View {
        GridRow {
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            Text(formatter.usd(value)).font(.priceCaption)
        }
    }
}

private extension Decimal {
    var double: Double { NSDecimalNumber(decimal: self).doubleValue }
}

#Preview {
    let container = AppContainer.preview
    NavigationStack {
        MarketView(viewModel: MarketViewModel(candles: container.candles,
                                              events: container.marketEvents(interval:)),
                   makeTrade: { side, livePrice in
                       TradeViewModel(side: side, livePrice: livePrice,
                                      wallet: container.ledger, orders: container.placeOrder)
                   })
    }
    .withPreviewDependencies()
}

extension OrderSide: @retroactive Identifiable {
    public var id: String { rawValue }
}
