//
//  LiveActivityControlling.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Start, update and end the position Live Activity. A protocol so the
//  Portfolio logic is unit-tested with a fake instead of ActivityKit.
//

import Domain

@MainActor
protocol LiveActivityControlling: Sendable {
    /// False when the user has turned Live Activities off for the app in Settings.
    var isAvailable: Bool { get }
    /// True while an activity is on the Lock Screen, including one left over from a previous launch.
    var isActive: Bool { get }

    func start(_ snapshot: PortfolioSnapshot) async throws
    func update(_ snapshot: PortfolioSnapshot) async
    func end() async
}
