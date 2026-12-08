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
            .navigationTitle(viewModel.side == .buy ? "Buy BTC" : "Sell BTC")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .task { viewModel.onAppear() }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            WalletBalancesRow(wallet: viewModel.wallet)

            Picker("Unit", selection: $viewModel.unit) {
                ForEach(TradeViewModel.Unit.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            AmountInputField(text: $viewModel.amountText, unit: viewModel.unit.rawValue,
                             error: viewModel.errorMessage)

            PercentChips(onSelect: viewModel.selectPercent)

            OrderEstimateRow(estimate: viewModel.estimate, isUSDAmount: viewModel.unit == .usd,
                             price: viewModel.price)

            Spacer()

            Button(action: viewModel.confirm) {
                Group {
                    if viewModel.isLoading(for: .execute) {
                        ProgressView()
                    } else {
                        Text(viewModel.side == .buy ? "Buy at market" : "Sell at market")
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.side == .buy ? Color.priceUp : Color.priceDown)
            .disabled(!viewModel.canConfirm)
        }
    }
}
