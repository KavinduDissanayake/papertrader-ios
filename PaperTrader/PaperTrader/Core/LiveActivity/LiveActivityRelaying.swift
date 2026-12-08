//
//  LiveActivityRelaying.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The push relay keeps the Lock Screen price moving while iOS has the app
//  suspended: it knows the activity's push token and the wallet, adds the live
//  price and sends ActivityKit pushes through APNs. See docs/live-activity-push-plan.md.
//

import Foundation

/// What the relay needs for one install's Live Activity. The wallet is paper money; no personal data.
struct LiveActivityRegistration: Encodable, Equatable, Sendable {
    let installID: String
    /// The ActivityKit push token as lowercase hex, the form APNs expects.
    let pushToken: String
    let usd: Decimal
    let btc: Decimal
    /// "sandbox" for debug builds, "production" for TestFlight and the App Store.
    let environment: String
}

protocol LiveActivityRelaying: Sendable {
    func register(_ registration: LiveActivityRegistration) async throws
    func end(installID: String) async throws
}
