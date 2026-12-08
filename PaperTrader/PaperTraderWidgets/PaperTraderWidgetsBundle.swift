//
//  PaperTraderWidgetsBundle.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import WidgetKit
import SwiftUI
import DesignSystem

@main
struct PaperTraderWidgetsBundle: WidgetBundle {

    init() {
        FontRegistry.registerAll()   // the extension is its own process: the app's registration does not reach it
    }

    var body: some Widget {
        PortfolioWidget()
        PositionLiveActivity()
    }
}
