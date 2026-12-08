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

    init(viewModel: HistoryViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List(viewModel.trades) { TradeRow(trade: $0) }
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
