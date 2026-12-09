# Modules & layers

The business logic lives in a local Swift package, `PaperTraderKit`, split into three
modules. `Package.swift` declares which module may import which, so a wrong import is a
**compile error**, not a code-review comment.

```mermaid
flowchart BT
    Domain[Domain<br/>models · protocols · engine · use cases<br/>Foundation only]
    Data[Data<br/>REST · WebSocket · SwiftData] --> Domain
    DS[DesignSystem<br/>tokens · formatters · components] --> Domain
    App[PaperTrader app<br/>Views · ViewModels · AppContainer] --> Data
    App --> DS
    App --> Domain
```

| Module | Contains | May import | Must not import |
|---|---|---|---|
| **Domain** | `Wallet`, `Trade`, `Candle`, `PriceTick`, `MarketOrder`, errors, repository protocols, `TradingEngine`, `OrderValidationRule`s, use cases | Foundation | SwiftUI, SwiftData, Data |
| **Data** | HTTP + WebSocket clients, DTOs, `PersistenceActor`, `MarketStore` | Domain, SwiftData, Network | SwiftUI, DesignSystem |
| **DesignSystem** | colours, fonts, `PriceFormatter` (USD), components with `#Preview` | SwiftUI, Charts, Domain value types | Data |
| **App** | screens, ViewModels, `AppContainer` (dependency injection) | all of the above | — |

## Why this split

- **Testable core.** `Domain` has no framework code, so the engine and rules are tested
  as plain Swift with no simulator.
- **Swappable details.** The app depends on protocols such as `CandleProviding` and
  `TradeRecording`. Replacing URLSession or SwiftData touches only `Data` and
  `AppContainer`.
- **KMP-ready.** `Domain` + `Data` map one-to-one to a Kotlin Multiplatform shared
  module; the SwiftUI layer would not change.

## Models vs DTOs

Domain models are the app's own concepts. What Binance sends is decoded into **DTOs** in
`Data` (`KlineDTO`, `StreamEventDTO`) and converted into Domain models. `Wallet`,
`MarketOrder` and `Trade` never come from a server — they are created and stored on the
device.
