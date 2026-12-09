//
//  AppDependencies.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One view modifier that injects every app-wide dependency (composition root
//  + router) into the environment. The App, previews and UI tests all call the
//  same `.withAppDependencies(...)`, so a new dependency is added in ONE place
//  instead of chaining `.environment(...)` calls everywhere.
//

import SwiftUI
import DesignSystem

/// Owns the app-wide dependencies for the lifetime of the view tree and puts
/// them in the environment. `@State` keeps one instance across re-renders.
struct AppDependenciesModifier: ViewModifier {
    @State private var container: AppContainer
    @State private var router: Router
    /// In-app notification banners; `RootView` hosts them, any screen posts with `show(...)`.
    @State private var banners = BannerCenter()
    /// One Portfolio model for the whole app: it owns the Lock Screen Live Activity, which runs on every tab.
    @State private var portfolio: PortfolioViewModel
    /// Production only: previews must not put a real Live Activity on the Lock Screen.
    private let startsLiveActivity: Bool

    init(container: AppContainer, router: Router, startsLiveActivity: Bool) {
        _container = State(initialValue: container)
        _router = State(initialValue: router)
        let actions = DefaultPortfolioActions(wallet: container.ledger, market: container.marketStore,
                                              liveActivity: PositionLiveActivity())
        _portfolio = State(initialValue: PortfolioViewModel(actions: actions))
        self.startsLiveActivity = startsLiveActivity
    }

    func body(content: Content) -> some View {
        content
            .environment(\.appContainer, container)
            .environment(router)
            .environment(banners)
            .environment(portfolio)
            .task { if startsLiveActivity { await portfolio.start() } }
    }
}

extension View {
    /// Production wiring. The App passes its one container so the background refresh shares the ledger;
    /// the modifier keeps the first container and router in `@State`, so re-renders never replace them.
    func withAppDependencies(container: AppContainer) -> some View {
        modifier(AppDependenciesModifier(container: container, router: Router(), startsLiveActivity: true))
            .schedulesBackgroundPriceRefresh(container.backgroundRefresh)
    }

    /// Preview / test wiring with fakes — use in every `#Preview`.
    @MainActor func withPreviewDependencies(router: Router? = nil) -> some View {
        FontRegistry.registerAll()   // previews don't run the App's init
        return modifier(AppDependenciesModifier(container: .preview, router: router ?? Router(), startsLiveActivity: false))
    }
}

// MARK: - Environment plumbing

private struct AppContainerKey: EnvironmentKey {
    static let defaultValue = AppContainer(inMemory: true)   // only used if a view is shown without withAppDependencies()
}

extension EnvironmentValues {
    /// Composition root, read with `@Environment(\.appContainer)`.
    var appContainer: AppContainer {
        get { self[AppContainerKey.self] }
        set { self[AppContainerKey.self] = newValue }
    }
}
