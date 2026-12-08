//
//  PortfolioViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Balances, live total value and P&L against the starting $10,000,
//  plus resetting the account.
//

import Foundation
import Observation
import Domain

nonisolated enum PortfolioActionId: ActionIdType {
    case loadWallet
    case reset
}

@MainActor
@Observable
final class PortfolioViewModel: BaseViewModel<PortfolioActionId> {

    private(set) var wallet: Wallet?
    private(set) var price: Decimal?

    @ObservationIgnored private let walletRepository: any WalletRepository
    @ObservationIgnored private let market: any MarketSnapshotProviding

    init(wallet: any WalletRepository, market: any MarketSnapshotProviding) {
        self.walletRepository = wallet
        self.market = market
        super.init()
    }

    var totalValue: Decimal? {
        guard let wallet, let price else { return nil }
        return wallet.totalValue(at: price)
    }

    var profitAndLoss: Decimal? {
        totalValue.map { $0 - Wallet.initial.totalValue(at: 0) }
    }

    /// P&L as a fraction of the starting balance: 0.0125 = +1.25 %.
    var profitAndLossFraction: Decimal? {
        profitAndLoss.map { $0 / Wallet.initialUSD }
    }

    func load() {
        let repository = walletRepository
        dispatch(.loadWallet, work: { try await repository.wallet() },
                 onSuccess: { [weak self] in self?.wallet = $0 })
    }

    func refreshPrice() async {
        if let tick = await market.latestTick() { price = tick.price }
    }

    func reset() {
        let repository = walletRepository
        dispatch(.reset, work: { try await repository.reset() },
                 onSuccess: { [weak self] in self?.wallet = .initial })
    }
}
