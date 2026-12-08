//
//  PaperTraderApp.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  App entry point. Creates the composition root once and puts it (with the
//  router) in the SwiftUI environment for the whole tree; the background
//  price refresh uses the same container, so both share one ledger.
//

import SwiftUI
import DesignSystem

@main
struct PaperTraderApp: App {

    /// Covers the app with the animated continuation of the launch screen, once per launch.
    @State private var isSplashing = true
    @Environment(\.scenePhase) private var scenePhase
    /// UI tests pass `-uiTesting` to start from a fresh in-memory wallet instead of the device's ledger.
    private let container = AppContainer(inMemory: ProcessInfo.processInfo.arguments.contains("-uiTesting"))

    init() {
        // Custom fonts live in the DesignSystem package, so they are registered
        // in code once at launch instead of via Info.plist.
        FontRegistry.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .withAppDependencies(container: container)

                if isSplashing {
                    SplashView { isSplashing = false }
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // The foreground WebSocket stops here; ask iOS to keep the price fresh from now on.
            if phase == .background { container.backgroundRefresh.scheduleNext() }
        }
        .backgroundTask(.appRefresh(BackgroundPriceService.taskIdentifier)) { [container] in
            await container.backgroundRefresh.refresh()
        }
    }
}
