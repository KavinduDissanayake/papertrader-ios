# PaperTrader

Native iOS BTC/USD paper trading simulator (SwiftUI, iOS 17+).

Monorepo: `PaperTrader/` app + `PaperTraderKit/` Swift package (Domain, Data, DesignSystem).

## Open and run

1. Open `PaperTrader/PaperTrader.xcodeproj` in Xcode.
2. Pick the **PaperTrader** scheme and an iPhone simulator.
3. Press **Run** (⌘R). Tests: **Product → Test** (⌘U).

Xcode resolves the Swift packages on first open; no other setup is needed.

## Project layout

- `PaperTraderKit/Sources/Domain`: models, trading rules and use cases (Foundation only).
- `PaperTraderKit/Sources/Data`: Binance REST and WebSocket, SwiftData ledger.
- `PaperTraderKit/Sources/DesignSystem`: tokens, formatters and shared components.
- `PaperTrader/PaperTrader/Features/<Feature>/`: one thin screen view and its view model.
  Small sub-views live in `Components/`, one per file, each with a `#Preview`.

## Localization

All user-facing text lives in String Catalogs (`Localizable.xcstrings`): one in the app, one in
`DesignSystem` and one in `Domain` (error messages). Keys are snake_case and say where the text is used
(`tab_market` → "Market", `portfolio_reset_button` → "Reset account"); every key has a comment for
translators. Code uses the key, never the English text: `Text("history_title")`, or
`String(localized: "error_offline", bundle: .module)` inside the packages.

## Code style: SwiftLint

The repo is linted with [SwiftLint](https://github.com/realm/SwiftLint) using `.swiftlint.yml` at the root.

```bash
brew install swiftlint
swiftlint            # report issues
swiftlint --fix      # auto-fix spacing and alignment
```

Why it helps on a large team:

- **One style, no debate.** Alignment, spacing and naming are checked by the tool, so code reviews stay on
  behaviour instead of formatting.
- **Smaller, cleaner diffs.** When everyone's editor produces the same layout, a pull request shows only the
  lines that really changed.
- **Catches bugs early.** Rules such as `force_try`, `empty_count` and `first_where` flag risky or slow code
  before it reaches review.
- **Easy onboarding.** New engineers learn the house style from the linter's messages, not from tribal
  knowledge.
- **Explicit exceptions.** A rule can only be skipped with an inline `swiftlint:disable` comment that says
  why, so every exception is visible in review.
