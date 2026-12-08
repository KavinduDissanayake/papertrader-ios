# PaperTrader

Native iOS BTC/USD paper trading simulator (SwiftUI, iOS 17+).

Monorepo: `PaperTrader/` app + `PaperTraderKit/` Swift package (Domain, Data, DesignSystem, Utils).

## Open and run

1. Open `PaperTrader/PaperTrader.xcodeproj` in Xcode.
2. Pick the **PaperTrader** scheme and an iPhone simulator.
3. Press **Run** (⌘R). Tests: **Product → Test** (⌘U).

Xcode resolves the Swift packages on first open; no other setup is needed.

## Project layout

- `PaperTraderKit/Sources/Domain`: models, trading rules and use cases (Foundation only).
- `PaperTraderKit/Sources/Data`: Binance REST and WebSocket, SwiftData ledger.
- `PaperTraderKit/Sources/DesignSystem`: tokens, formatters and shared components.
- `PaperTraderKit/Sources/Utils`: shared helpers with no app knowledge (logging).
- `PaperTrader/PaperTrader/Features/<Feature>/`: one thin screen view and its view model.
  Small sub-views live in `Components/`, one per file, each with a `#Preview`.

## Logging

Use `Log` from `Utils` instead of `print`: `Log.debug`, `.info`, `.network`, `.success`, `.warning`, `.error`.
Each line starts with an emoji (🐛 ℹ️ 🌐 ✅ ⚠️ ❌). In Xcode's console, warnings show yellow and errors red.
Every HTTP request and response (method, URL, status, time, headers, pretty JSON body) is logged by
an Alamofire event monitor; WebSocket connects and closes are logged too. Secret headers are masked
and long bodies are cut at 2,000 characters.

**Release builds log nothing.** Every call compiles away under `#if DEBUG`, and the network monitor is
not attached. Filter the console by subsystem `com.kdmobileapps.PaperTrader`.

## Background refresh

While the app is in the background, `Core/Background/BackgroundPriceService` fetches one BTC price over
REST, updates the Lock Screen Live Activity and reloads the widgets, then schedules the next run
(`BGAppRefreshTask`, id `com.kdmobileapps.PaperTrader.price-refresh`). It is scheduled when the app
goes to the background.

iOS limits:

- **Opportunistic.** iOS decides when (and whether) it runs, based on battery, network and how often
  the app is used. 15 minutes is the earliest it may run, not a promise; hours apart is normal.
- **Off when** the user swipes the app away, turns off Background App Refresh, or uses Low Power Mode.
- **Real time needs a server.** A Live Activity cannot fetch data itself, and iOS suspends the app when
  it leaves the screen. The correct fix is ActivityKit push notifications: a backend that reads the price
  and sends pushes through APNs with the team's APNs key. This project has no backend by design.
- **Demo keep-alive.** So the price still moves on the Lock Screen, the app plays silent audio while the
  Live Activity switch is on (`BackgroundKeepAlive`, `audio` background mode). That stops iOS suspending
  it, and the Live Activity updates every 5 seconds. App Review rejects this, it costs battery, and it
  ends when the app is force-quit; a shipped app would use push instead. When updates do stop, the
  Lock Screen shows "Updated … ago".
- The Simulator never runs it by itself.

To trigger a run in the debugger: run on a device, send the app to the background, pause in Xcode and
type in the LLDB console:

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.kdmobileapps.PaperTrader.price-refresh"]
```

Then resume. Logs use the `BackgroundRefresh` category in Console.app.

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
