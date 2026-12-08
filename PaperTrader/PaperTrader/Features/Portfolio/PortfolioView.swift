//
//  PortfolioView.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import SwiftUI
import Domain
import DesignSystem

struct PortfolioView: View {

    @State private var viewModel: PortfolioViewModel
    @State private var isConfirmingReset = false

    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    init(viewModel: PortfolioViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            Section("Total value") {
                Text(viewModel.totalValue.map(usd.usd) ?? "—")
                    .font(.priceHero)
                if let pnl = viewModel.profitAndLoss {
                    Text((pnl >= 0 ? "+" : "−") + usd.usd(abs(pnl)))
                        .font(.priceBody)
                        .foregroundStyle(pnl >= 0 ? Color.priceUp : Color.priceDown)
                        .accessibilityLabel("Profit and loss \(pnl >= 0 ? "up" : "down") \(usd.usd(abs(pnl)))")
                }
            }
            Section("Balances") {
                LabeledContent("USD", value: viewModel.wallet.map { usd.usd($0.usd) } ?? "—")
                LabeledContent("BTC", value: viewModel.wallet.map { btc.btc($0.btc) } ?? "—")
                LabeledContent("BTC price", value: viewModel.price.map(usd.usd) ?? "Waiting for price")
            }
            Section {
                Button("Reset account", role: .destructive) { isConfirmingReset = true }
                    .disabled(viewModel.isLoading(for: .reset))
                    // Anchored on the button so the popover points at it, not at the top of the list.
                    .confirmationDialog("Reset account?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                        Button("Reset", role: .destructive) { viewModel.reset() }
                    } message: {
                        Text("All trades will be deleted. This cannot be undone.")
                    }
            } footer: {
                Text("Clears all trades and restores $10,000.")
            }
        }
        .navigationTitle("Portfolio")
        .onAppear { viewModel.load() }
        .task {
            while !Task.isCancelled {
                await viewModel.refreshPrice()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}
