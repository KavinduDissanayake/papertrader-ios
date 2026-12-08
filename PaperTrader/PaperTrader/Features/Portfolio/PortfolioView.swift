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

    init(viewModel: PortfolioViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            Section("portfolio_total_value") {
                Text(viewModel.totalValue.map(usd.usd) ?? "—")
                    .font(.priceHero)
                if let pnl = viewModel.profitAndLoss, let fraction = viewModel.profitAndLossFraction {
                    ProfitLossLabel(amount: pnl, fraction: fraction)
                }
            }
            .listRowBackground(Color.groupedCard)

            BalancesSection(wallet: viewModel.wallet, price: viewModel.price)
                .listRowBackground(Color.groupedCard)

            LiveActivitySection(isOn: $viewModel.isLiveActivityOn,
                                isAvailable: viewModel.isLiveActivityAvailable,
                                isReady: viewModel.wallet != nil,
                                hasFailed: viewModel.error(for: .startLiveActivity) != nil)
                .listRowBackground(Color.groupedCard)

            Section {
                Button("portfolio_reset_button", role: .destructive) { isConfirmingReset = true }
                    .disabled(viewModel.isLoading(for: .reset))
                    // Anchored on the button so the popover points at it, not at the top of the list.
                    .confirmationDialog("portfolio_reset_confirm_title", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                        Button("portfolio_reset_confirm_action", role: .destructive) { viewModel.reset() }
                    } message: {
                        Text("portfolio_reset_confirm_message")
                    }

            } footer: {
                Text("portfolio_reset_footer")
            }
            .listRowBackground(Color.groupedCard)
        }
        .groupedListBackground()
        .navigationTitle("portfolio_title")
        .onAppear { viewModel.load() }
        .task {
            while !Task.isCancelled {
                await viewModel.refreshPrice()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

#Preview {
    let container = AppContainer.preview
    NavigationStack {
        PortfolioView(viewModel: PortfolioViewModel(actions: DefaultPortfolioActions(wallet: container.ledger,
                                                                                     market: container.marketStore,
                                                                                     liveActivity: PositionLiveActivity())))
    }
    .withPreviewDependencies()
}
