//
//  ViewFactory.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Maps a `Destination` to the concrete SwiftUI view. This is the only place
//  that knows which view belongs to which destination, so views stay
//  decoupled from each other (a screen never imports another screen).
//
//  Each ViewModel and its feature `Actions` are built here from
//  `AppContainer`, keeping dependency wiring out of the views.
//

import SwiftUI

@MainActor
struct ViewFactory {

    let container: AppContainer

    /// Root screen of a tab.
    @ViewBuilder
    func root(for tab: AppTab) -> some View {
        switch tab {
        case .market:
            let marketActions = DefaultMarketActions(candles: container.candles, events: container.marketEvents(interval:))
            // MarketView keeps the first ViewModel in @State, so re-renders don't reopen the feed.
            MarketView(viewModel: MarketViewModel(actions: marketActions)) { side, livePrice in
                TradeViewModel(side: side, livePrice: livePrice,
                               actions: DefaultTradeActions(wallet: container.ledger, orders: container.placeOrder))
            }
        case .portfolio:
            PortfolioView(viewModel: PortfolioViewModel(actions: DefaultPortfolioActions(wallet: container.ledger,
                                                                                         market: container.marketStore,
                                                                                         liveActivity: PositionLiveActivity())))
        case .history:
            HistoryView(viewModel: HistoryViewModel(actions: DefaultHistoryActions(ledger: container.ledger)))
        }
    }

    /// Screen pushed for a destination.
    @ViewBuilder
    func view(for destination: Destination) -> some View {
        switch destination {
        case .placeholder(let title):
            Text(title).navigationTitle(title)
        }
    }
}
