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
    /// Sends the push token and wallet to the relay; `nil` while no relay is configured.
    private let pushSync: LiveActivityPushSync?
    private var tokenTask: Task<Void, Never>?

    init(pushSync: LiveActivityPushSync? = nil) {
        self.pushSync = pushSync
        if let activity { observePushToken(of: activity) }
    }

    var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }
    /// False once the user swipes the activity away on the Lock Screen, so the switch can show it and restart it.
    var isActive: Bool { activity.map { [.active, .stale].contains($0.activityState) } ?? false }

    func start(_ snapshot: PortfolioSnapshot) async throws {
        guard !isActive else { return }
        // A push token only when a relay can use it; otherwise the app alone updates the activity.
        let activity = try Activity.request(attributes: PositionActivityAttributes(), content: content(snapshot),
                                            pushType: pushSync == nil ? nil : .token)
        self.activity = activity
        observePushToken(of: activity)
        await pushSync?.snapshotChanged(snapshot)
    }

    func update(_ snapshot: PortfolioSnapshot) async {
        await activity?.update(content(snapshot))
        await pushSync?.snapshotChanged(snapshot)
    }

    func end() async {
        tokenTask?.cancel()
        await activity?.end(nil, dismissalPolicy: .immediate)
        activity = nil
        await pushSync?.ended()
    }

    /// The token arrives shortly after `request` and can rotate; the relay needs the current one.
    private func observePushToken(of activity: Activity<PositionActivityAttributes>) {
        guard let pushSync else { return }
        tokenTask?.cancel()
        tokenTask = Task {
            for await token in activity.pushTokenUpdates { await pushSync.tokenChanged(token) }
        }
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
