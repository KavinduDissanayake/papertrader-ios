//
//  PortfolioWidget.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Home Screen (small, medium) and Lock Screen (rectangular) widget:
//  total value, profit and loss against $10,000, and the BTC price.
//

import WidgetKit
import SwiftUI

struct PortfolioWidget: Widget {

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PortfolioWidget", provider: PortfolioTimelineProvider()) { entry in
            PortfolioWidgetView(snapshot: entry.snapshot)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("widget_portfolio_name")
        .description("widget_portfolio_description")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

#Preview("Small", as: .systemSmall) {
    PortfolioWidget()
} timeline: {
    PortfolioEntry(date: .now, snapshot: .sampleProfit)
    PortfolioEntry(date: .now, snapshot: .sampleLoss)
    PortfolioEntry(date: .now, snapshot: .sampleNoPrice)
}

#Preview("Medium", as: .systemMedium) {
    PortfolioWidget()
} timeline: {
    PortfolioEntry(date: .now, snapshot: .sampleProfit)
    PortfolioEntry(date: .now, snapshot: .sampleLoss)
    PortfolioEntry(date: .now, snapshot: .sampleNoPrice)
}

#Preview("Lock Screen", as: .accessoryRectangular) {
    PortfolioWidget()
} timeline: {
    PortfolioEntry(date: .now, snapshot: .sampleProfit)
    PortfolioEntry(date: .now, snapshot: .sampleLoss)
    PortfolioEntry(date: .now, snapshot: .sampleNoPrice)
}
