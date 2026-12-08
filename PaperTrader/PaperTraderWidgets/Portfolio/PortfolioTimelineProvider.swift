//
//  PortfolioTimelineProvider.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Builds the widget timeline: the wallet from the ledger shared with the
//  app (App Group) and the BTC price from Binance REST.
//

import WidgetKit
import Domain
import Data

struct PortfolioTimelineProvider: TimelineProvider {

    /// WidgetKit allows a few dozen refreshes a day; every 15 minutes stays inside that budget.
    private static let refreshInterval: TimeInterval = 15 * 60

    func placeholder(in context: Context) -> PortfolioEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (PortfolioEntry) -> Void) {
        // The widget gallery must answer at once: no disk or network there.
        guard !context.isPreview else { return completion(.sample) }
        Task { completion(await Self.currentEntry()) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<PortfolioEntry>) -> Void) {
        Task {
            let entry = await Self.currentEntry()
            completion(Timeline(entries: [entry], policy: .after(entry.date.addingTimeInterval(Self.refreshInterval))))
        }
    }

    private static func currentEntry() async -> PortfolioEntry {
        // No readable ledger yet (the app was never opened): show the starting wallet.
        let ledger = PersistenceActor.sharedStoreURL.flatMap { try? PersistenceActor.make(storeURL: $0) }
        let wallet = (try? await ledger?.wallet()) ?? .initial
        // No price (offline): the views show a dash for every value that needs one.
        let price = await BinancePriceTicker(client: AlamofireHTTPClient()).latestPrice()
        return PortfolioEntry(date: .now, snapshot: PortfolioSnapshot(wallet: wallet, price: price))
    }
}
