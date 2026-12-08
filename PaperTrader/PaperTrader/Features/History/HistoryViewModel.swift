//
//  HistoryViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Observation
import Domain

@MainActor
@Observable
final class HistoryViewModel: BaseViewModel<HistoryActionId> {

    private(set) var trades: [Trade] = []

    @ObservationIgnored private let actions: any HistoryActions

    init(actions: any HistoryActions) {
        self.actions = actions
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
        let actions = self.actions
        dispatch(.loadTrades, work: { try await actions.loadTrades() },
                 onSuccess: { [weak self] in self?.trades = $0.sorted { $0.executedAt > $1.executedAt } })
    }
}
