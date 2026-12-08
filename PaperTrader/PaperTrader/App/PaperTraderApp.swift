//
//  PaperTraderApp.swift
//  PaperTrader
//
//  App entry point. Creates the composition root and the router once and
//  puts them in the SwiftUI environment for the whole view tree.
//

import SwiftUI

@main
struct PaperTraderApp: App {

    @State private var container = AppContainer()
    @State private var router = Router()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.appContainer, container)
                .environment(router)
        }
    }
}

// MARK: - Environment plumbing

private struct AppContainerKey: EnvironmentKey {
    @MainActor static let defaultValue = AppContainer()
}

extension EnvironmentValues {
    /// Composition root, read with `@Environment(\.appContainer)`.
    var appContainer: AppContainer {
        get { self[AppContainerKey.self] }
        set { self[AppContainerKey.self] = newValue }
    }
}
