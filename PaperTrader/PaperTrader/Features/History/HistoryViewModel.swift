//
//  HistoryViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Observation
import Domain

nonisolated enum HistoryActionId: ActionIdType {
    case loadTrades
}

@MainActor
@Observable
final class HistoryViewModel: BaseViewModel<HistoryActionId> {

    private(set) var trades: [Trade] = []

    @ObservationIgnored private let ledger: any TradeLedgerReading

    init(ledger: any TradeLedgerReading) {
        self.ledger = ledger
        super.init()
    }

    /// Trades grouped by calendar day, newest day and newest trade first.
    var days: [(day: Date, trades: [Trade])] {
        let calendar = Calendar.current
        return Dictionary(grouping: trades) { calendar.startOfDay(for: $0.executedAt) }
            .map { (day: $0.key, trades: $0.value) }
            .sorted { $0.day > $1.day }
    }

    /// Newest first.
    func load() {
        let ledger = self.ledger
        dispatch(.loadTrades, work: { try await ledger.trades() },
                 onSuccess: { [weak self] in self?.trades = $0.sorted { $0.executedAt > $1.executedAt } })
    }
}
