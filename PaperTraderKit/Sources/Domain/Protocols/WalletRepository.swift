//
//  WalletRepository.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Persistent storage of the user's balances.
//

import Foundation

/// Reads and resets the paper wallet. Writes happen only through `TradeExecuting`
/// so a balance change is never persisted without its matching trade record.
public protocol WalletRepository: Sendable {

    /// Current wallet. Seeds `Wallet.initial` on first launch.
    func wallet() async throws -> Wallet

    /// Resets to `Wallet.initial` and clears the trade ledger atomically.
    func reset() async throws
}
