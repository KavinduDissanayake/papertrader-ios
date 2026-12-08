//
//  PortfolioEntry.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One point on the widget timeline: the wallet valued at the price of that moment.
//

import WidgetKit
import Domain

struct PortfolioEntry: TimelineEntry {
    let date: Date
    let snapshot: PortfolioSnapshot

    /// Placeholder and widget gallery content.
    static let sample = PortfolioEntry(date: .now, snapshot: .sampleProfit)
}
