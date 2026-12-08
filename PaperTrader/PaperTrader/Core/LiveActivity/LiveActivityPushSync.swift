//
//  LiveActivityPushSync.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Decides when the relay hears about the Live Activity: once the push token
//  is known, again when the token rotates or the wallet changes (a trade or a
//  reset), and once more when the activity ends. Price ticks alone send
//  nothing; the relay fetches the price itself.
//

import Foundation
import OSLog
import Domain

@MainActor
final class LiveActivityPushSync {

    private let relay: any LiveActivityRelaying
    private let installID: String
    private let environment: String
    private let logger = Logger(subsystem: "com.kdmobileapps.PaperTrader", category: "LiveActivityPush")

    private var token: String?
    private var wallet: (usd: Decimal, btc: Decimal)?
    private var sentRegistration: LiveActivityRegistration?

    init(relay: any LiveActivityRelaying, installID: String, environment: String) {
        self.relay = relay
        self.installID = installID
        self.environment = environment
    }

    func tokenChanged(_ token: Data) async {
        self.token = token.map { String(format: "%02x", $0) }.joined()
        await sendIfChanged()
    }

    func snapshotChanged(_ snapshot: PortfolioSnapshot) async {
        wallet = (snapshot.usd, snapshot.btc)
        await sendIfChanged()
    }

    func ended() async {
        defer { token = nil; sentRegistration = nil }
        guard sentRegistration != nil else { return }
        do { try await relay.end(installID: installID) } catch {
            // The relay drops the activity anyway once APNs reports the token as gone.
            logger.error("Relay end failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func sendIfChanged() async {
        guard let token, let wallet else { return }
        let registration = LiveActivityRegistration(installID: installID, pushToken: token,
                                                    usd: wallet.usd, btc: wallet.btc, environment: environment)
        guard registration != sentRegistration else { return }
        do {
            try await relay.register(registration)
            sentRegistration = registration
        } catch {
            // Best effort: the activity still updates while the app is open; the next change retries.
            logger.error("Relay register failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

extension LiveActivityPushSync {

    /// The relay from Info.plist (`PTLiveActivityRelayURL`, set by the `LIVE_ACTIVITY_RELAY_URL`
    /// build setting). `nil` while no relay is configured, so the activity then runs app-updated only.
    static func configured(bundle: Bundle = .main, defaults: UserDefaults = .standard) -> LiveActivityPushSync? {
        guard let value = bundle.object(forInfoDictionaryKey: "PTLiveActivityRelayURL") as? String,
              !value.isEmpty, let url = URL(string: value), url.scheme == "https" else { return nil }
        return LiveActivityPushSync(relay: HTTPLiveActivityRelay(baseURL: url),
                                    installID: installID(in: defaults),
                                    environment: apnsEnvironment)
    }

    /// A random id per install, so the relay keys activities without knowing who the user is.
    private static func installID(in defaults: UserDefaults) -> String {
        let key = "live_activity_install_id"
        if let existing = defaults.string(forKey: key) { return existing }
        let new = UUID().uuidString
        defaults.set(new, forKey: key)
        return new
    }

    private static var apnsEnvironment: String {
        #if DEBUG
        "sandbox"
        #else
        "production"
        #endif
    }
}
