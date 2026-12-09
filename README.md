![PaperTrader: BTC/USD paper trading for iPhone and iPad](docs/banner.png)

# PaperTrader

A native paper-trading simulator for BTC/USD on iPhone and iPad. It shows a live candlestick chart from Binance, fills
market orders locally at the live price against a mock $10,000 wallet, and keeps the trade history on
the device. No account, no backend, no real money.

## Demo

A 2 min 40 s walkthrough on the iPhone simulator: live chart and intervals, buy and sell, portfolio,
reset, the Lock Screen Live Activity, and light and dark mode.

[<img src="docs/video/demo-poster.png" width="220" alt="Watch the PaperTrader demo video">](docs/video/demo.mp4)

**[Watch the demo video](docs/video/demo.mp4)** (MP4, 2 MB)

## Screenshots

| Market | Trade | Portfolio | History | Lock Screen |
|---|---|---|---|---|
| ![Market](docs/screenshots/market-dark.png) | ![Trade](docs/screenshots/trade-dark.png) | ![Portfolio](docs/screenshots/portfolio-dark.png) | ![History](docs/screenshots/history-dark.png) | ![Lock Screen](docs/screenshots/lock-screen.png) |

### iPad

The same build runs on iPad. The layout fills the wider screen, the tabs move to the top bar, and the
trade form opens as a centred sheet. All five UI tests pass on the iPad Air 11-inch simulator.

| Market | Trade | Portfolio | History |
|---|---|---|---|
| ![Market on iPad](docs/screenshots/ipad-market-dark.png) | ![Trade on iPad](docs/screenshots/ipad-trade-dark.png) | ![Portfolio on iPad](docs/screenshots/ipad-portfolio-dark.png) | ![History on iPad](docs/screenshots/ipad-history-dark.png) |

## Open and run

Requirements: **Xcode 27** (the project uses the Xcode 27 project format), Swift 6 language mode,
deployment target **iOS 17.0**. It has been run on the iOS 27.2 iPhone and iPad simulators, not on a physical device.

1. Open `PaperTrader/PaperTrader.xcodeproj` in Xcode.
2. Pick the **PaperTrader** scheme and an iPhone or iPad simulator.
3. Press **Run** (⌘R). Tests: **Product → Test** (⌘U).

Xcode resolves the Swift packages on first open; no other setup is needed.

## What it does

- **Chart:** 500 candles over REST on load (`/api/v3/klines`), drawn with Swift Charts; six intervals.
  The last chart is cached on disk and shown first.
- **Live price:** one combined WebSocket stream (trades and the current candle) updates the price and
  the chart.
- **Orders:** Buy and Sell are market orders filled locally at the latest WebSocket price, read inside
  the use case at execution, not from the screen. No network call is made.
- **Wallet:** starts at $10,000 and 0 BTC. Money is `Decimal` everywhere.
- **Portfolio:** total value is BTC × live price + USD, with profit and loss against the start.
- **History:** every trade is saved with SwiftData and survives a restart.
- **USD only:** Binance quotes USDT; the UI always shows USD.
- **Extras:** Home Screen widget, Lock Screen Live Activity and Dynamic Island.

## Architecture

MVVM with one `Actions` protocol per feature, on top of a local Swift package with compiler-enforced
layers: `Domain` (models, rules, use cases; Foundation only) ← `Data` (Binance, SwiftData) and
`DesignSystem` (tokens, formatters, components). The app target holds the screens and wires everything
in `AppContainer`; dependencies are injected through protocols, so every view model is tested with fakes.

Details: [overview](docs/architecture/README.md) · [action-driven MVVM](docs/architecture/action-driven-mvvm.md) ·
[modules](docs/architecture/modules.md) · [navigation](docs/architecture/navigation.md)

## Edge cases

| Scenario | Behaviour |
|---|---|
| Offline at launch | Cached chart is shown, the status pill says offline, trading is disabled |
| Connection drops | Reconnects with exponential backoff (1 s to 30 s) plus jitter, then backfills missed candles |
| Stale price (over 5 s old) | Trading is blocked; the pill says "Price stale" |
| Binance closes the socket (24 h limit) | Reconnects silently |
| REST host blocked (HTTP 451) | Falls back to the `data-api.binance.vision` mirror |
| Stream host blocked or down | Switches to the `data-stream.binance.vision` mirror and stays on the host that works |
| Rate limited (HTTP 429 or 418) | Waits for `Retry-After` when it is 10 s or less and tries once more; a longer wait is shown as an error |
| Many trades per second | The price label updates at most once every 150 ms and always ends on the newest price; orders use the newest price |
| Saved wallet cannot be opened | The app runs on a temporary wallet and an alert says this session's trades will not be saved |
| Malformed stream message | Skipped; the stream continues |
| Zero, invalid or too-large amount | Button disabled, reason shown inline before the tap |
| More decimals than the currency has | The keystroke is dropped: 2 places for USD, 8 for BTC, in the user's own decimal format (`InputPattern` in `Utils`) |
| Double tap on confirm | One order: the view model ignores a second tap, and the use case is serialized |
| App killed mid-trade | Each trade stores the wallet after it and is saved in one write, so the state stays consistent |
| Background and foreground | Chart is saved on the way out, history is backfilled on return |

## Trade-offs and known limits

- **Alamofire** is the only external dependency. It sits behind the `HTTPClient` protocol in one file,
  and its event monitor drives the request logging. `URLSession` would do the single GET just as well;
  swapping it is a one-file change.
- **Live Activity in the background** uses a demo-only keep-alive; see Background refresh below.
- **UI test** uses the live Binance feed and is skipped when there is no network.

## Tests

Every test has a `// Why:` comment above it that says what it protects.

| Layer | Where | Count | What it covers |
|---|---|---|---|
| Unit (package) | `PaperTraderKit/Tests` | 95 | Trading engine and rounding, validation rules, use cases, DTO decoding, price-stream reconnects, persistence, formatters, logging |
| Integration (package) | `PaperTraderKit/Tests/DataTests/Integration` | 4 | Socket → price stream → market store → order → ledger on disk, wired with the real types and a fake socket |
| Unit (app) | `PaperTrader/PaperTraderTests` | 52 | View models, Live Activity service, background refresh |
| Performance (app) | `MarketViewModelTests` | 1 | 10,000 live events through the Market view model |
| UI (app) | `PaperTrader/PaperTraderUITests` | 5 | Four end-to-end flows on the real screens, plus launch time; pass on the iPhone and iPad simulators |

Integration tests:

- A price from the socket fills an order, and the trade is still there after the store is reopened.
- After a dropped connection, the next order fills at the price from the new connection.
- A stale price is refused and nothing is written.
- Two $6,000 buys at the same time cannot both spend a $10,000 balance.

UI tests start the app with `-uiTesting`, which gives it a fresh in-memory wallet, so they never touch
the saved ledger. They use the live Binance price and are skipped, not failed, when there is no network.

- A fresh account shows $10,000 and no trades.
- Buy at market, then find the trade in History.
- Buy, then sell with Max: no BTC is left.
- Reset account: History is empty and the balance is back to $10,000.

Run them:

```bash
cd PaperTraderKit && xcodebuild test -scheme PaperTraderKit-Package -destination 'platform=iOS Simulator,name=iPhone 17'
```

```bash
cd PaperTrader && xcodebuild test -project PaperTrader.xcodeproj -scheme PaperTrader -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Performance

Measured on the iOS 27.2 simulator (iPhone 17) on an Apple silicon Mac. Simulator numbers are a
baseline for comparison, not device numbers.

| What | Result |
|---|---|
| 10,000 live price events through `MarketViewModel` (XCTest `measure`) | 0.28 s average, 58.8 MB peak memory |
| Cold launch to first frame (`XCTApplicationLaunchMetric`, Debug build) | 3.6 s on the simulator |
| Memory while trading on live prices (Release build) | 48.8 MB footprint, 51.9 MB peak |
| Hangs (Time Profiler, 25 s of live prices) | None recorded |
| Leaks from app code (Instruments Leaks and `leaks`, Release build, after a buy and every tab) | None, and no retain cycles |

Instruments does list four 32-byte blocks (128 bytes in total). None has an app frame or an app
library as its owner. With allocation stacks recorded, the `leaks` tool traces the launch-time blocks
to the Objective-C runtime loading the app's images (`map_images_nolock`), before any app code runs;
one 32-byte block has no recorded stack. The count stays at four however long the app runs.

Profiling found one real problem, now fixed: the Live Activity keep-alive used `AVAudioEngine`, which
left about 150 small blocks behind inside Apple's audio framework. It now loops one second of silence
with a single `AVAudioPlayer`, and those blocks are gone.

### Instruments screenshots (Release build)

**Leaks.** Four 32-byte system blocks (128 bytes), none owned by the app.

![Instruments Leaks: four 32-byte blocks, no app library as owner](docs/performance/leaks.png)

**Allocations.** Memory stays flat while live prices stream in.

![Instruments Allocations: flat memory graph over the recording](docs/performance/allocations.png)

**Time Profiler.** 1.8 s of CPU over a 25 s recording, no hangs, thermal state nominal.

![Instruments Time Profiler: CPU usage, no hangs](docs/performance/time-profiler.png)

Record a trace yourself with the app running on a booted simulator:

```bash
xcrun xctrace record --template 'Time Profiler' --device booted --attach PaperTrader --time-limit 25s --output time-profiler.trace
```

## Project layout

- `PaperTraderKit/Sources/Domain`: models, trading rules and use cases (Foundation only).
- `PaperTraderKit/Sources/Data`: Binance REST and WebSocket, SwiftData ledger.
- `PaperTraderKit/Sources/DesignSystem`: tokens, formatters and shared components.
- `PaperTraderKit/Sources/Utils`: shared helpers with no app knowledge (logging, reusable input patterns).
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
