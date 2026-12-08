//
//  PersistenceActor.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  SwiftData storage for the trade ledger. The wallet is not stored on its
//  own: every trade carries `walletAfter`, so the current wallet is the last
//  trade's snapshot (or the starting wallet). One write per trade means the
//  wallet and the ledger can never disagree after a crash.
//

import Foundation
import SwiftData
import WidgetKit
import Domain

@Model
final class TradeRecord {
    @Attribute(.unique) var id: UUID
    var side: String
    // Decimals stored as strings so no precision is lost on the way to disk.
    var price: String
    var btcAmount: String
    var usdAmount: String
    var executedAt: Date
    var walletUSD: String
    var walletBTC: String

    init(_ trade: Trade) {
        id = trade.id
        side = trade.side.rawValue
        price = trade.price.description
        btcAmount = trade.btcAmount.description
        usdAmount = trade.usdAmount.description
        executedAt = trade.executedAt
        walletUSD = trade.walletAfter.usd.description
        walletBTC = trade.walletAfter.btc.description
    }

    /// `nil` if the stored row is corrupt; it is skipped rather than crashing the app.
    func toDomain() -> Trade? {
        guard let side = OrderSide(rawValue: side),
              let price = Decimal(binance: price),
              let btc = Decimal(binance: btcAmount),
              let usd = Decimal(binance: usdAmount),
              let walletUSD = Decimal(binance: walletUSD),
              let walletBTC = Decimal(binance: walletBTC) else { return nil }
        return Trade(id: id, side: side, price: price, btcAmount: btc, usdAmount: usd,
                     executedAt: executedAt, walletAfter: Wallet(usd: walletUSD, btc: walletBTC))
    }
}

@ModelActor
public actor PersistenceActor: WalletRepository, TradeLedgerReading, TradeRecording {

    /// On-disk store for the app; pass `inMemory: true` for previews, or `storeURL` to pick the file (tests).
    public static func make(inMemory: Bool = false, storeURL: URL? = nil) throws -> PersistenceActor {
        // SwiftData shares a store between configurations with the same name in one process, so an in-memory
        // store named "default" could write to (and reset) the app's on-disk ledger: give each one its own name.
        let config = if let storeURL {
            ModelConfiguration(url: storeURL)
        } else if inMemory {
            ModelConfiguration(UUID().uuidString, isStoredInMemoryOnly: true)
        } else {
            ModelConfiguration()
        }
        return PersistenceActor(modelContainer: try ModelContainer(for: TradeRecord.self, configurations: config))
    }

    /// Newest first.
    public func trades() throws -> [Trade] {
        let descriptor = FetchDescriptor<TradeRecord>(sortBy: [SortDescriptor(\.executedAt, order: .reverse)])
        return try modelContext.fetch(descriptor).compactMap { $0.toDomain() }
    }

    public func record(_ trade: Trade) throws {
        modelContext.insert(TradeRecord(trade))
        try modelContext.save()
        reloadWidgets()
    }

    public func wallet() throws -> Wallet {
        var descriptor = FetchDescriptor<TradeRecord>(sortBy: [SortDescriptor(\.executedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDomain()?.walletAfter ?? .initial
    }

    public func reset() throws {
        try modelContext.delete(model: TradeRecord.self)
        try modelContext.save()
        reloadWidgets()
    }

    /// The widget reads this ledger: redraw it whenever the wallet changes, whoever made the change.
    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
