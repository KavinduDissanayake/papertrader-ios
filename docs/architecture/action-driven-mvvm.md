# Action-driven MVVM

> Our own architecture choice (not a requirement of the brief). It is based on an
> action-driven MVVM / UDF pattern I designed and used in production, upgraded here to
> Swift Concurrency and `@Observable`.

## The problem it solves

In plain MVVM every ViewModel re-implements the same bookkeeping for every async call:
an `isLoading` flag, an `errorMessage`, a `Task` to cancel, a guard against double taps.
That code is repetitive and easy to get wrong.

## The idea

Every async thing a screen does is an **action** with an id. The base class does the
bookkeeping per action; the screen only says *what* to run and *what to do with the result*.

```swift
enum TradeActionId: ActionIdType {
    case loadWallet
    case execute
}

dispatch(.execute,
         work: { try await executeOrder(order) },     // what to run
         onSuccess: { trade in self.lastTrade = trade }) // typed result
```

The view reads the state for that action:

```swift
PrimaryActionButton(title: "Buy", isLoading: viewModel.isLoading(for: .execute))
if let error = viewModel.error(for: .execute) { ErrorBanner(message: error.localizedDescription) }
```

## Flow

```mermaid
sequenceDiagram
    participant V as View
    participant VM as ViewModel (BaseViewModel)
    participant UC as Use case
    V->>VM: user taps Buy → dispatch(.execute)
    VM->>VM: cancel previous .execute, isLoading[.execute] = true, clear error
    VM->>UC: await work()
    alt success
        UC-->>VM: Trade
        VM->>VM: onSuccess(trade)
    else failure
        UC-->>VM: throws TradingError
        VM->>VM: errors[.execute] = error
    else cancelled
        VM->>VM: ignore (screen left / re-dispatched)
    end
    VM->>VM: isLoading[.execute] = false
    VM-->>V: @Observable change → re-render
```

## What the base class gives every screen

| Feature | API | Example use |
|---|---|---|
| Per-action loading | `isLoading(for:)` | spinner on the chart only, button disabled while a trade runs |
| Per-action error | `error(for:)` | "Insufficient USD balance." under the amount field |
| Typed results | `onSuccess: (T) -> Void` | no `Any`, no `as?` casts |
| Cancellation | re-dispatch cancels the old task; `cancel(_:)`, `cancelAll()` | leaving the screen stops work |
| Streams | `bind(_:stream:onElement:)` | the live WebSocket price feed |
| Hooks | `onStatusUpdate`, `onActionSucceeded`, `onActionFailed` | logging / analytics in one place |

## Streams (`bind`)

The live price is not request/response, so `bind` subscribes to an `AsyncStream`. The
action counts as "loading" until the first element arrives, then every element is
delivered on the main actor. `cancel(.streamMarket)` or `cancelAll()` stops it.

## SOLID in this layer

- **S** — the base class only manages action lifecycle; business rules live in use cases.
- **O** — adding an action means adding an enum case and a `dispatch` call; nothing central grows.
- **D** — ViewModels receive use-case **protocols** from `AppContainer`, never concrete classes.

## Files

- `PaperTrader/PaperTrader/Core/Architecture/ActionIdType.swift`
- `PaperTrader/PaperTrader/Core/Architecture/BaseViewModel.swift`
- Tests: `PaperTrader/PaperTraderTests/Core/BaseViewModelTests.swift`
