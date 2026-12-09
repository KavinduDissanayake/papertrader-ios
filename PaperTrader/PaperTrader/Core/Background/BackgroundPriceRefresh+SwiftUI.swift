//
//  BackgroundPriceRefresh+SwiftUI.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-09.
//
//  SwiftUI wiring for the background price refresh, so the App file stays a plain
//  list of what is installed. Two pieces, because SwiftUI splits them that way:
//  the task handler belongs to the Scene, the scene-phase observer to a View.
//

import SwiftUI

extension Scene {
    /// Runs the price refresh when iOS wakes the app for its background task.
    func withBackgroundPriceRefresh(container: AppContainer) -> some Scene {
        backgroundTask(.appRefresh(BackgroundPriceService.taskIdentifier)) { [container] in
            await container.backgroundRefresh.refresh()
        }
    }
}

/// Asks iOS for the next background refresh each time the app leaves the foreground.
private struct BackgroundRefreshScheduling: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    let refresh: any BackgroundPriceRefreshing

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase) { _, phase in
            // The foreground WebSocket stops here; ask iOS to keep the price fresh from now on.
            if phase == .background { refresh.scheduleNext() }
        }
    }
}

extension View {
    func schedulesBackgroundPriceRefresh(_ refresh: any BackgroundPriceRefreshing) -> some View {
        modifier(BackgroundRefreshScheduling(refresh: refresh))
    }
}

#Preview {
    Text(verbatim: "Background refresh")
        .schedulesBackgroundPriceRefresh(AppContainer.preview.backgroundRefresh)
}
