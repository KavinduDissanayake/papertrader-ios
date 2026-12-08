//
//  HistoryView.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import SwiftUI
import Domain
import DesignSystem

struct HistoryView: View {

    @State private var viewModel: HistoryViewModel

    private let usd = PriceFormatter()
    private let btc = BTCFormatter()

    init(viewModel: HistoryViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List(viewModel.trades) { trade in
            HStack {
                VStack(alignment: .leading) {
                    Text(trade.side == .buy ? "Buy" : "Sell")
                        .foregroundStyle(trade.side == .buy ? Color.priceUp : Color.priceDown)
                        .font(.headline)
                    Text(trade.executedAt, format: .dateTime.day().month().hour().minute().second())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text(btc.btc(trade.btcAmount)).font(.priceBody)
                    Text("\(usd.usd(trade.usdAmount)) @ \(usd.usd(trade.price))")
                        .font(.priceCaption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .overlay {
            if viewModel.trades.isEmpty, !viewModel.isLoading(for: .loadTrades) {
                ContentUnavailableView("No trades yet", systemImage: "clock.arrow.circlepath",
                                       description: Text("Your buys and sells will show here."))
            }
        }
        .navigationTitle("History")
        .onAppear { viewModel.load() }
    }
}
