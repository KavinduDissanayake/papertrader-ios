//
//  HistoryActions.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The History tab's side effect: reading the trade ledger.
//

import Foundation
import Domain

/// Nonisolated so `dispatch` can call it from its `@Sendable` work closure, off the main actor.
nonisolated protocol HistoryActions: Sendable {
    func loadTrades() async throws -> [Trade]
}

nonisolated final class DefaultHistoryActions: HistoryActions {

    private let ledger: any TradeLedgerReading

    init(ledger: any TradeLedgerReading) {
        self.ledger = ledger
    }

    func loadTrades() async throws -> [Trade] {
        try await ledger.trades()
    }
}
