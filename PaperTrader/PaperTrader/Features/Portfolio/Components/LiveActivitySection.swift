//
//  LiveActivitySection.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  "Show on Lock Screen" switch for the position Live Activity.
//

import SwiftUI

struct LiveActivitySection: View {
    @Binding var isOn: Bool
    /// False when Live Activities are turned off for the app in Settings.
    let isAvailable: Bool
    /// False until the wallet has loaded: there is nothing to show yet.
    let isReady: Bool
    let hasFailed: Bool

    var body: some View {
        Section {
            Toggle(isOn: $isOn) {
                Label("portfolio_live_activity_toggle", systemImage: "lock.iphone")
            }
            .disabled(!isAvailable || !isReady)
        } footer: {
            Text(footer)
        }
    }

    private var footer: LocalizedStringKey {
        if !isAvailable { return "portfolio_live_activity_unavailable" }
        if hasFailed { return "portfolio_live_activity_failed" }
        return "portfolio_live_activity_footer"
    }
}

#Preview("Off") {
    List { LiveActivitySection(isOn: .constant(false), isAvailable: true, isReady: true, hasFailed: false) }
}

#Preview("On") {
    List { LiveActivitySection(isOn: .constant(true), isAvailable: true, isReady: true, hasFailed: false) }
}

#Preview("Turned off in Settings") {
    List { LiveActivitySection(isOn: .constant(false), isAvailable: false, isReady: true, hasFailed: false) }
}
