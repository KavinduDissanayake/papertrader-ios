//
//  TradeLedgerRepository.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Read access to executed trades, newest first.
//

import Foundation

/// Chronological ledger of completed trades.
public protocol TradeLedgerReading: Sendable {

    /// All trades, most recent first.
    func trades() async throws -> [Trade]
}

/// Atomic write of one trade and the resulting wallet in a single transaction.
/// Separated from reading (Interface Segregation) so screens that only
/// display history cannot execute trades.
public protocol TradeRecording: Sendable {

    /// Persists `trade` and `trade.walletAfter` together, or neither.
    func record(_ trade: Trade) async throws
}
