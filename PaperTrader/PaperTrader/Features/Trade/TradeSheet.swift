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

    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    init(viewModel: TradeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let trade = viewModel.executedTrade {
                    filled(trade)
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
            balances

            Picker("Unit", selection: $viewModel.unit) {
                ForEach(TradeViewModel.Unit.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            AmountInputField(text: $viewModel.amountText, unit: viewModel.unit.rawValue,
                             error: viewModel.errorMessage)

            PercentChips(onSelect: viewModel.selectPercent)

            estimateRow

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

    private var balances: some View {
        HStack {
            if let wallet = viewModel.wallet {
                Label(usd.usd(wallet.usd), systemImage: "dollarsign.circle")
                Spacer()
                Label(btc.btc(wallet.btc), systemImage: "bitcoinsign.circle")
            } else {
                ProgressView()
            }
        }
        .font(.priceCaption)
        .foregroundStyle(.secondary)
    }

    private var estimateRow: some View {
        HStack {
            Text("≈").foregroundStyle(.secondary)
            if let estimate = viewModel.estimate {
                Text(viewModel.unit == .usd ? btc.btc(estimate) : usd.usd(estimate))
            } else {
                Text("—")
            }
            Spacer()
            if let price = viewModel.price {
                Text("@ \(usd.usd(price))").foregroundStyle(.secondary)
            }
        }
        .font(.priceBody)
        .accessibilityElement(children: .combine)
    }

    private func filled(_ trade: Trade) -> some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.priceUp)
            Text(trade.side == .buy ? "Bought \(btc.btc(trade.btcAmount))" : "Sold \(btc.btc(trade.btcAmount))")
                .textStyle(.title)
            Text("for \(usd.usd(trade.usdAmount)) at \(usd.usd(trade.price))")
                .textStyle(.body)
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}
