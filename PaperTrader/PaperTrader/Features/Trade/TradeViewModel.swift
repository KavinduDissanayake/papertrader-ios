//
//  TradeViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Buy / Sell sheet: amount in USD or BTC, percent shortcuts, a live
//  estimate, and the confirm action. Validation and execution live in
//  `PlaceOrderUseCase`; this only turns text into an order and shows results.
//

import Foundation
import Observation
import Domain

nonisolated enum TradeActionId: ActionIdType {
    case loadWallet
    case execute
}

@MainActor
@Observable
final class TradeViewModel: BaseViewModel<TradeActionId> {

    enum Unit: String, CaseIterable, Identifiable {
        case usd = "USD", btc = "BTC"
        var id: String { rawValue }
    }

    let side: OrderSide
    var unit: Unit
    var amountText = ""
    private(set) var wallet: Wallet?
    private(set) var executedTrade: Trade?

    @ObservationIgnored private let livePrice: @MainActor () -> Decimal?
    @ObservationIgnored private let walletRepository: any WalletRepository
    @ObservationIgnored private let orders: any OrderPlacing
    @ObservationIgnored private let engine = TradingEngine()

    init(side: OrderSide,
         livePrice: @escaping @MainActor () -> Decimal?,
         wallet: any WalletRepository,
         orders: any OrderPlacing) {
        self.side = side
        self.unit = side == .buy ? .usd : .btc
        self.livePrice = livePrice
        self.walletRepository = wallet
        self.orders = orders
        super.init()
    }

    // MARK: - Derived state

    var price: Decimal? { livePrice() }

    /// Parsed amount in the user's own decimal format ("1,5" or "1.5"); nil when not a positive number.
    var amount: Decimal? {
        let trimmed = amountText.trimmingCharacters(in: .whitespaces)
        guard let value = Decimal(string: trimmed, locale: .current) ?? Decimal(string: trimmed),
              value > 0 else { return nil }
        return value
    }

    /// The other side of the order at the live price: BTC for a USD amount, USD for a BTC amount.
    var estimate: Decimal? {
        guard let amount, let price, price > 0 else { return nil }
        return unit == .usd ? amount / price : amount * price
    }

    var canConfirm: Bool {
        amount != nil && price != nil && wallet != nil && !isLoading(for: .execute)
    }

    var errorMessage: String? {
        guard let error = error(for: .execute) ?? error(for: .loadWallet) else { return nil }
        return (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }

    // MARK: - Actions

    func onAppear() {
        let repository = walletRepository
        dispatch(.loadWallet,
                 work: { try await repository.wallet() },
                 onSuccess: { [weak self] in self?.wallet = $0 })
    }

    func selectPercent(_ fraction: Decimal) {
        guard let wallet else { return }
        switch engine.amount(fraction: fraction, side: side, wallet: wallet) {
        case .usd(let value): unit = .usd; amountText = Self.format(value)
        case .btc(let value): unit = .btc; amountText = Self.format(value)
        }
    }

    func confirm() {
        guard let amount else { return }
        let order = MarketOrder(side: side, amount: unit == .usd ? .usd(amount) : .btc(amount))
        let orders = self.orders
        dispatch(.execute,
                 work: { try await orders.execute(order) },
                 onSuccess: { [weak self] trade in
                     self?.executedTrade = trade
                     self?.wallet = trade.walletAfter
                 })
    }

    /// Writes a number back into the field in the user's decimal format, without grouping.
    private static func format(_ value: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 8
        return formatter.string(from: value as NSDecimalNumber) ?? "\(value)"
    }
}
