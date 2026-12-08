//
//  AppContainer.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Design note — Composition root
//  -------------------------------
//  The ONLY place in the app that creates concrete types. Everything else
//  depends on Domain protocols (Dependency Inversion). Services are created
//  once here and injected — no `.shared` singletons.
//
//  It grows phase by phase: each new repository / use case is wired here.
//

import Foundation
import Domain

@MainActor
final class AppContainer {

    let tradingEngine = TradingEngine()

    init() {}

#if DEBUG
    /// Container for SwiftUI previews and tests; never touches network or disk.
    static let preview = AppContainer()
#endif
}
