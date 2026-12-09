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
import DesignSystem
import Utils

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
    @ObservationIgnored private let actions: any TradeActions
    @ObservationIgnored private let engine = TradingEngine()
    @ObservationIgnored private let inputFormatter = AmountInputFormatter()

    init(side: OrderSide,
         livePrice: @escaping @MainActor () -> Decimal?,
         actions: any TradeActions) {
        self.side = side
        self.unit = side == .buy ? .usd : .btc
        self.livePrice = livePrice
        self.actions = actions
        super.init()
    }

    // MARK: - Derived state

    /// Whether the amount field may hold `text`: a decimal with no more places than the unit has
    /// (2 for USD, 8 for BTC), so nothing is typed that the order would silently round away.
    func acceptsAmountText(_ text: String) -> Bool {
        InputPattern.decimalAmount(maxFractionDigits: unit == .usd ? Decimal.usdScale : Decimal.btcScale)
            .matches(text)
    }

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
        amount != nil && price != nil && wallet != nil && balanceError == nil && !isLoading(for: .execute)
    }

    /// More than the wallet holds. Known before the tap, so the button is disabled and the reason is
    /// shown inline; the use case still checks again against the price at execution.
    private var balanceError: TradingError? {
        guard let amount, let wallet, let estimate else { return nil }
        let spendsUSD = side == .buy
        let spend = (unit == .usd) == spendsUSD ? amount : estimate   // the amount in the currency being spent
        if spendsUSD { return spend > wallet.usd ? .insufficientUSD(required: spend, available: wallet.usd) : nil }
        return spend > wallet.btc ? .insufficientBTC(required: spend, available: wallet.btc) : nil
    }

    var errorMessage: String? {
        guard let error = error(for: .execute) ?? error(for: .loadWallet) ?? balanceError else { return nil }
        return (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }

    // MARK: - Actions

    func onAppear() {
        let actions = self.actions
        dispatch(.loadWallet,
                 work: { try await actions.loadWallet() },
                 onSuccess: { [weak self] in self?.wallet = $0 })
    }

    func selectPercent(_ fraction: Decimal) {
        guard let wallet else { return }
        switch engine.amount(fraction: fraction, side: side, wallet: wallet) {
        case .usd(let value): unit = .usd; amountText = inputFormatter.string(value)
        case .btc(let value): unit = .btc; amountText = inputFormatter.string(value)
        }
    }

    func confirm() {
        // A second tap before the button redraws as disabled must not place a second order.
        guard canConfirm, let amount else { return }
        let order = MarketOrder(side: side, amount: unit == .usd ? .usd(amount) : .btc(amount))
        let actions = self.actions
        dispatch(.execute,
                 work: { try await actions.placeOrder(order) },
                 onSuccess: { [weak self] trade in
                     self?.executedTrade = trade
                     self?.wallet = trade.walletAfter
                 })
    }
}
