//
//  TradeSheet.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One-screen market order: amount (USD or BTC), percent shortcuts, live
//  estimate, confirm. After a fill it shows what was executed.
//

import SwiftUI
import Domain
import DesignSystem

struct TradeSheet: View {

    @State private var viewModel: TradeViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(BannerCenter.self) private var banners: BannerCenter?
    private let btc = BTCFormatter()
    /// Same slim height as the Buy / Sell bar that opened the sheet.
    private let confirmHeight: CGFloat = 50

    init(viewModel: TradeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let trade = viewModel.executedTrade {
                    TradeFilledView(trade: trade) { dismiss() }
                } else {
                    form
                }
            }
            .padding(Spacing.md)
            .background(Color.groupedBackground.ignoresSafeArea())
            .navigationTitle(viewModel.side == .buy ? "trade_sheet_buy_title" : "trade_sheet_sell_title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common_close") { dismiss() } }
            }
        }
        .task { viewModel.onAppear() }
        // Posted once the sheet is gone, so the banner is visible on the screen underneath.
        .onDisappear { announceFill() }
    }

    private func announceFill() {
        guard let trade = viewModel.executedTrade else { return }
        let amount = btc.btc(trade.btcAmount)
        banners?.show(.success, title: trade.side == .buy
                      ? String(localized: "trade_bought_amount \(amount)")
                      : String(localized: "trade_sold_amount \(amount)"))
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            WalletBalancesRow(wallet: viewModel.wallet)
                .groupedCard()

            Picker("trade_unit_picker", selection: $viewModel.unit) {
                ForEach(TradeViewModel.Unit.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            AmountInputField(text: $viewModel.amountText, unit: viewModel.unit.rawValue,
                             error: viewModel.errorMessage, focusOnAppear: true,
                             accepts: viewModel.acceptsAmountText)

            PercentChips(onSelect: viewModel.selectPercent)

            OrderEstimateRow(estimate: viewModel.estimate, isUSDAmount: viewModel.unit == .usd,
                             price: viewModel.price)
                .groupedCard()

            Spacer()

            Button(action: viewModel.confirm) {
                Group {
                    if viewModel.isLoading(for: .execute) {
                        ProgressView()
                    } else {
                        Text(viewModel.side == .buy ? "trade_buy_at_market" : "trade_sell_at_market")
                    }
                }
                .font(.labelText)
                .frame(maxWidth: .infinity, minHeight: confirmHeight)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(viewModel.side == .buy ? Color.tradeBuy : Color.tradeSell)
            .disabled(!viewModel.canConfirm)
        }
    }
}

#Preview("Buy") {
    let container = AppContainer.preview
    TradeSheet(viewModel: TradeViewModel(side: .buy, livePrice: { 47_850 },
                                         actions: DefaultTradeActions(wallet: container.ledger, orders: container.placeOrder)))
        .withPreviewDependencies()
}

#Preview("Sell") {
    let container = AppContainer.preview
    TradeSheet(viewModel: TradeViewModel(side: .sell, livePrice: { 47_850 },
                                         actions: DefaultTradeActions(wallet: container.ledger, orders: container.placeOrder)))
        .withPreviewDependencies()
}
