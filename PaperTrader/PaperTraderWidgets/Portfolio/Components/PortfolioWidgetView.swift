//
//  PortfolioWidgetView.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Picks the layout for the widget family the system is drawing.
//

import WidgetKit
import SwiftUI
import Domain

struct PortfolioWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: PortfolioSnapshot

    var body: some View {
        switch family {
        case .systemMedium: PortfolioMediumView(snapshot: snapshot)
        case .accessoryRectangular: PortfolioAccessoryView(snapshot: snapshot)
        default: PortfolioSmallView(snapshot: snapshot)
        }
    }
}

#Preview("Light") { PortfolioWidgetView(snapshot: .sampleProfit).padding().preferredColorScheme(.light) }
#Preview("Dark") { PortfolioWidgetView(snapshot: .sampleLoss).padding().preferredColorScheme(.dark) }
