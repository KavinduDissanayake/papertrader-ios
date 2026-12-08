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
        List {
            ForEach(viewModel.days, id: \.day) { day in
                Section {
                    ForEach(day.trades) { TradeRow(trade: $0) }
                } header: {
                    Text(day.day, format: .dateTime.weekday(.wide).day().month(.wide))
                }
                .listRowBackground(Color.groupedCard)
            }
        }
        .groupedListBackground()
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

#Preview {
    NavigationStack {
        HistoryView(viewModel: HistoryViewModel(actions: DefaultHistoryActions(ledger: AppContainer.preview.ledger)))
    }
    .withPreviewDependencies()
}
