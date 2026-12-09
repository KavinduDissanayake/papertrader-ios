# Architecture

PaperTrader uses **Clean Architecture** split into Swift Package modules, with an
**action-driven MVVM** presentation layer on top.

| Document | What it covers |
|---|---|
| [Modules & layers](modules.md) | `Domain`, `Data`, `DesignSystem`, the app, and the dependency rules between them |
| [Action-driven MVVM](action-driven-mvvm.md) | `BaseViewModel`, `ActionId`, `dispatch`, `bind`, and why it was chosen |
| [Navigation](navigation.md) | `Router`, `Destination`, `ViewFactory`, one stack per tab |

## The picture in one diagram

```mermaid
flowchart TD
    V[SwiftUI View] -->|user intent| VM[ViewModel<br/>BaseViewModel&lt;ActionId&gt;]
    VM -->|dispatch / bind| UC[Use case<br/>Domain]
    UC --> E[TradingEngine<br/>+ validation rules]
    UC --> P[Repository protocols<br/>Domain]
    D[Data layer<br/>Binance REST · WebSocket · SwiftData] -.implements.-> P
    VM -->|@Observable state| V
```

Arrows point in the direction of dependency. `Domain` depends on nothing; everything
else depends on `Domain`.
