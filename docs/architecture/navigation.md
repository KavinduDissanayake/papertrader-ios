# Navigation: Router + ViewFactory

> Our own architecture choice (not from the brief), carried over from the router
> pattern I've used in earlier SwiftUI apps, rebuilt here with `@Observable`.

## Pieces

| Type | Responsibility |
|---|---|
| `AppTab` | the three tabs: Market, Portfolio, History |
| `Destination` | every screen that can be pushed — a `Hashable` enum, so the stack is plain data |
| `Router` | **only** navigation state: selected tab + one `[Destination]` path per tab |
| `ViewFactory` | turns a `Destination` into a view, and builds ViewModels from `AppContainer` |
| `RootView` | `TabView` → one `NavigationStack(path:)` per tab, bound to the router |

```mermaid
flowchart LR
    V[Any view] -->|router.push(.x)| R[Router<br/>selectedTab · paths per tab]
    R -->|path binding| NS[NavigationStack of the tab]
    NS -->|navigationDestination| F[ViewFactory]
    F -->|builds VM from AppContainer| S[Destination screen]
```

## Rules

1. **Views never create other screens.** They call `router.push(.destination)`; the
   factory decides which view that is. Screens stay decoupled.
2. **The router stores navigation, not app data.** Wallet, trades and prices live in use
   cases and ViewModels. Mixing them makes state impossible to reason about.
3. **One stack per tab.** Switching tabs never loses your place in another tab.
   Re-tapping the current tab pops it to root, like system apps.
4. **Injected, not a singleton.** `PaperTraderApp` creates one `Router` and puts it in the
   environment; tests create their own.

## Usage

```swift
@Environment(Router.self) private var router

Button("Details") { router.push(.placeholder(title: "Details")) }
router.pop()
router.popToRoot()
router.select(.portfolio)
```

## Why it helps

- **Testable**: the whole navigation state is an array of enums — `RouterTests`
  checks push/pop/tab behaviour without any UI.
- **Deep links / restoration**: building a path is just building an array.
- **SOLID**: Router = navigation only (S); new screens = new enum case + one factory
  branch (O); views depend on the router, not on each other (D).

## Files

- `PaperTrader/PaperTrader/Core/Navigation/` — `Destination.swift`, `Router.swift`, `ViewFactory.swift`
- `PaperTrader/PaperTrader/Features/Root/RootView.swift`
- Tests: `PaperTrader/PaperTraderTests/Core/RouterTests.swift`
