//
//  PositionLiveActivity.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  ActivityKit implementation: BTC price and position value on the Lock
//  Screen and in the Dynamic Island. The widget extension draws it.
//

@preconcurrency import ActivityKit   // Activity is not marked Sendable in the SDK
import Foundation
import Domain
import DesignSystem

@MainActor
final class PositionLiveActivity: LiveActivityControlling {

    /// After this long without a new price the system draws the content as stale ("Updated … ago").
    private let staleAfter: TimeInterval = 60
    /// Picks up an activity that survived an app relaunch, so the toggle and updates keep working.
    private var activity = Activity<PositionActivityAttributes>.activities.first
    /// Keeps the app running in the background so the price keeps moving on the Lock Screen (demo only).
    private let keepAlive = BackgroundKeepAlive()
    private var dismissalWatcher: Task<Void, Never>?

    var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }
    /// False once the user swipes the activity away on the Lock Screen, so the switch can show it and restart it.
    var isActive: Bool { activity.map { [.active, .stale].contains($0.activityState) } ?? false }

    func start(_ snapshot: PortfolioSnapshot) async throws {
        guard !isActive else { return }
        let activity = try Activity.request(attributes: PositionActivityAttributes(), content: content(snapshot))
        self.activity = activity
        keepAwake(while: activity)
    }

    func update(_ snapshot: PortfolioSnapshot) async {
        guard let activity else { return }
        if isActive { keepAwake(while: activity) }   // also covers an activity that survived a relaunch
        await activity.update(content(snapshot))
    }

    func end() async {
        stopKeepingAwake()
        await activity?.end(nil, dismissalPolicy: .immediate)
        activity = nil
    }

    private func keepAwake(while activity: Activity<PositionActivityAttributes>) {
        guard dismissalWatcher == nil else { return }
        keepAlive.start()
        // Swiped away on the Lock Screen: nothing left to update, so let iOS suspend the app again.
        dismissalWatcher = Task { [weak self] in
            for await state in activity.activityStateUpdates where state == .dismissed || state == .ended { break }
            self?.stopKeepingAwake()
        }
    }

    private func stopKeepingAwake() {
        keepAlive.stop()
        dismissalWatcher?.cancel()
        dismissalWatcher = nil
    }

    private func content(_ snapshot: PortfolioSnapshot) -> ActivityContent<PortfolioSnapshot> {
        // Counted from when the price arrived, not from this send: re-sending an old price must not make it look fresh.
        ActivityContent(state: snapshot, staleDate: (snapshot.updatedAt ?? .now).addingTimeInterval(staleAfter))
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
