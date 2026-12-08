//
//  FakeLiveActivity.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Records what the Portfolio logic asks the Live Activity to do.
//

import Domain
@testable import PaperTrader

@MainActor
final class FakeLiveActivity: LiveActivityControlling {
    var isAvailable = true
    var isActive = false
    var startError: (any Error)?
    private(set) var started: [PortfolioSnapshot] = []
    private(set) var updates: [PortfolioSnapshot] = []
    private(set) var endCount = 0

    func start(_ snapshot: PortfolioSnapshot) async throws {
        if let startError { throw startError }
        started.append(snapshot)
        isActive = true
    }

    func update(_ snapshot: PortfolioSnapshot) async {
        updates.append(snapshot)
    }

    func end() async {
        endCount += 1
        isActive = false
    }
}
