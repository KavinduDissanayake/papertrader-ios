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
                ContentUnavailableView("history_empty_title", systemImage: "clock.arrow.circlepath",
                                       description: Text("history_empty_message"))
            }
        }
        .navigationTitle("history_title")
        .onAppear { viewModel.load() }
    }
}
