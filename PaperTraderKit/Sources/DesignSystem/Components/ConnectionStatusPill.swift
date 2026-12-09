//
//  ConnectionStatusPill.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Shows the live-feed status in the market header. `stale` is a derived
//  state the view model computes when the last tick is too old to trade on.
//

import SwiftUI
import Domain

public struct ConnectionStatusPill: View {

    public enum Status: Equatable, Sendable {
        case live
        case connecting
        case reconnecting(attempt: Int)
        case stale
        case offline
    }

    private let status: Status

    public init(status: Status) {
        self.status = status
    }

    /// Convenience: derive from the domain connection state plus a staleness flag.
    public init(connection: ConnectionState, isStale: Bool) {
        switch connection {
        case .connected:                 self.status = isStale ? .stale : .live
        case .connecting:                self.status = .connecting
        case .reconnecting(let attempt): self.status = .reconnecting(attempt: attempt)
        case .offline:                   self.status = .offline
        case .disconnected:              self.status = isStale ? .stale : .connecting
        }
    }

    public var body: some View {
        Label(title, systemImage: icon)
            .font(.captionLabel)
            .padding(.horizontal, Spacing.sm + 2)
            .padding(.vertical, Spacing.xs)
            .background(tint.opacity(0.15), in: Capsule())
            .foregroundStyle(tint)
            .accessibilityLabel(String(localized: "connection_accessibility \(title)", bundle: .module))
    }

    private var title: String {
        switch status {
        case .live:                      return String(localized: "connection_live", bundle: .module)
        case .connecting:                return String(localized: "connection_connecting", bundle: .module)
        case .reconnecting(let attempt): return String(localized: "connection_reconnecting \(attempt)", bundle: .module)
        case .stale:                     return String(localized: "connection_stale", bundle: .module)
        case .offline:                   return String(localized: "connection_offline", bundle: .module)
        }
    }

    private var icon: String {
        switch status {
        case .live:         return "dot.radiowaves.left.and.right"
        case .connecting:   return "antenna.radiowaves.left.and.right"
        case .reconnecting: return "arrow.clockwise"
        case .stale:        return "clock.badge.exclamationmark"
        case .offline:      return "wifi.slash"
        }
    }

    private var tint: Color {
        switch status {
        case .live:                   return .priceUp
        case .connecting, .reconnecting: return .orange
        case .stale:                  return .orange
        case .offline:                return .priceDown
        }
    }
}

#Preview("All states") {
    VStack(alignment: .leading, spacing: Spacing.sm) {
        ConnectionStatusPill(status: .live)
        ConnectionStatusPill(status: .connecting)
        ConnectionStatusPill(status: .reconnecting(attempt: 3))
        ConnectionStatusPill(status: .stale)
        ConnectionStatusPill(status: .offline)
    }
    .padding()
}
