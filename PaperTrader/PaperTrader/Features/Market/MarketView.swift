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
import Domain
import DesignSystem

struct MarketView: View {

    @State private var viewModel: MarketViewModel
    @State private var tradeSide: OrderSide?
    @Environment(\.scenePhase) private var scenePhase
    @State private var isPaused = false
    @Environment(BannerCenter.self) private var banners: BannerCenter?
    @Environment(PortfolioViewModel.self) private var portfolio: PortfolioViewModel?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The trade sheet zooms out of the Buy / Sell button that opened it (iOS 18+).
    @Namespace private var tradeZoom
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
        // No ScrollView: the chart takes all the height left above the trade bar, so there is no dead gap.
        // Cards on the grouped background, like the List screens (Portfolio, History), so margins match.
        VStack(spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                // Re-evaluated every second so the pill turns "stale" even when no message arrives.
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    MarketHeader(price: viewModel.displayPrice, direction: labelDirection,
                                 connection: viewModel.connection, isStale: isStale(at: context.date),
                                 rangeOpen: viewModel.candles.first?.open)
                }
                if let range = viewModel.chartRange {
                    Divider()
                    MarketStatsRow(high: range.high, low: range.low, volume: range.volume)
                }
            }
            .groupedCard()

            Picker("market_interval_picker", selection: $viewModel.interval) {
                ForEach(CandleInterval.allCases) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)

            if let error = viewModel.error(for: .loadCandles) {
                ErrorBanner(message: error.localizedDescription, retry: viewModel.retry)
            }
            chart.groupedCard()
        }
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.sm)
        .background(Color.groupedBackground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            // Disabled unless the feed is live and fresh, so the user never opens an order `FreshPriceRule` would refuse.
            TimelineView(.periodic(from: .now, by: 1)) { context in
                TradeButtonBar(isEnabled: viewModel.connection == .connected && !isStale(at: context.date),
                               zoomNamespace: zoomNamespace) {
                    tradeSide = $0
                }
            }
        }
        .navigationTitle("market_title")
        .task { if viewModel.candles.isEmpty { viewModel.start() } }
        // Lifecycle stays here, not in a shared modifier: this screen owns the socket and is the
        // only one that reacts to scene phase. Extract `.onScenePhase` when a second screen needs it.
        // Returning goes background -> inactive -> active, so remember the pause instead of checking `old`.
        .onChange(of: scenePhase) { _, new in
            // The Live Activity needs the price while the app is in the background, so the socket stays open for it.
            if new == .background { viewModel.pause(keepsStreaming: portfolio?.isLiveActivityOn == true); isPaused = true }
            if new == .active, isPaused { isPaused = false; viewModel.resume() }
        }
        .onChange(of: viewModel.connection) { old, new in announceConnectionChange(from: old, to: new) }
        .sheet(item: $tradeSide) { side in
            TradeSheet(viewModel: makeTrade(side) { [viewModel] in viewModel.lastTick?.price })
                .presentationDetents([.large])
                .zoomTransition(sourceID: side, in: zoomNamespace)
        }
    }

    @ViewBuilder
    private var chart: some View {
        if viewModel.candles.isEmpty {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .opacity(viewModel.isLoading(for: .loadCandles) ? 1 : 0)
        } else {
            CandlestickChart(candles: viewModel.candles)
                .frame(maxHeight: .infinity)
        }
    }

    private var labelDirection: PriceLabel.Direction {
        switch viewModel.direction {
        case .up: .up
        case .down: .down
        case .flat: .flat
        }
    }

    /// No zoom when Reduce Motion is on: the sheet uses the system presentation instead.
    private var zoomNamespace: Namespace.ID? { reduceMotion ? nil : tradeZoom }

    /// Banners only for a live feed dropping and coming back, not for launch or pausing in the background.
    private func announceConnectionChange(from old: ConnectionState, to new: ConnectionState) {
        switch (old, new) {
        case (.connected, .reconnecting), (.connected, .offline):
            banners?.show(.warning, title: String(localized: "banner_connection_lost_title"),
                          message: String(localized: "banner_connection_lost_message"))
        case (.reconnecting, .connected), (.offline, .connected):
            banners?.show(.success, title: String(localized: "banner_back_online_title"))
        default:
            break
        }
    }

    private func isStale(at now: Date) -> Bool {
        guard let tick = viewModel.lastTick else { return true }
        return tick.age(now: now) > staleAfter
    }
}

#Preview {
    let container = AppContainer.preview
    NavigationStack {
        MarketView(viewModel: MarketViewModel(actions: DefaultMarketActions(candles: container.candles,
                                                                            events: container.marketEvents(interval:))),
                   makeTrade: { side, livePrice in
                       TradeViewModel(side: side, livePrice: livePrice,
                                      actions: DefaultTradeActions(wallet: container.ledger, orders: container.placeOrder))
                   })
    }
    .withPreviewDependencies()
}
