//
//  Destination.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Every screen the app can push onto a navigation stack. A `Hashable` enum
//  works directly with `NavigationStack(path:)`, so the whole stack is plain
//  data: easy to test, log, restore or deep-link into.
//
//  Cases grow as features land (trade detail, settings, …).
//

import Foundation

enum Destination: Hashable {
    /// Placeholder until feature screens exist; lets the router be tested now.
    case placeholder(title: String)
}

/// Top-level tabs. Each tab owns its own navigation stack.
enum AppTab: String, Hashable, CaseIterable, Identifiable {
    case market, portfolio, history

    var id: String { rawValue }
    var title: String {
        switch self {
        case .market:    String(localized: "tab_market")
        case .portfolio: String(localized: "tab_portfolio")
        case .history:   String(localized: "tab_history")
        }
    }
    var systemImage: String {
        switch self {
        case .market:    "chart.xyaxis.line"
        case .portfolio: "wallet.pass"
        case .history:   "clock.arrow.circlepath"
        }
    }
}
