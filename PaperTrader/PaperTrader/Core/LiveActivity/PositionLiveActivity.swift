//
//  PositionLiveActivity.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  ActivityKit implementation: BTC price and position value on the Lock
//  Screen and in the Dynamic Island. The widget extension draws it.
//

import ActivityKit
import Foundation
import Domain
import DesignSystem

@MainActor
final class PositionLiveActivity: LiveActivityControlling {

    /// The app only updates while it runs; after this long without an update the system draws the content as stale.
    private let staleAfter: TimeInterval = 60
    /// Picks up an activity that survived an app relaunch, so the toggle and updates keep working.
    private var activity = Activity<PositionActivityAttributes>.activities.first

    var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }
    /// False once the user swipes the activity away on the Lock Screen, so the switch can show it and restart it.
    var isActive: Bool { activity.map { [.active, .stale].contains($0.activityState) } ?? false }

    func start(_ snapshot: PortfolioSnapshot) async throws {
        guard !isActive else { return }
        activity = try Activity.request(attributes: PositionActivityAttributes(), content: content(snapshot))
    }

    func update(_ snapshot: PortfolioSnapshot) async {
        await activity?.update(content(snapshot))
    }

    func end() async {
        await activity?.end(nil, dismissalPolicy: .immediate)
        activity = nil
    }

    private func content(_ snapshot: PortfolioSnapshot) -> ActivityContent<PortfolioSnapshot> {
        ActivityContent(state: snapshot, staleDate: Date.now.addingTimeInterval(staleAfter))
    }
}

/// Updates whatever position activity is on the Lock Screen without owning one: the background
/// refresh runs with no Portfolio screen, so there is no `PositionLiveActivity` instance to ask.
struct RunningPositionActivity: LiveActivityRefreshing {
    func update(_ snapshot: PortfolioSnapshot, staleDate: Date) async {
        for activity in Activity<PositionActivityAttributes>.activities {
            await activity.update(ActivityContent(state: snapshot, staleDate: staleDate))
        }
    }
}
