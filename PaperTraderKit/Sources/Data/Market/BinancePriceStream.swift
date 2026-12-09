//
//  BinancePriceStream.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live BTC price + forming candle from Binance's combined WebSocket stream.
//  Reconnects with exponential backoff until the consumer cancels.
//

import Foundation
import Domain

public struct BinancePriceStream: PriceStreaming {

    private let connector: any WebSocketConnecting
    private let backoff: @Sendable (_ attempt: Int) -> Duration
    private let now: @Sendable () -> Date
    private let reachability: any NetworkReachability

    public init(session: URLSession = .shared) {
        self.init(connector: URLSessionWebSocketConnector(session: session),
                  // 1, 2, 4 … capped at 30 s, plus up to 1 s of jitter so many clients do not reconnect together.
                  // The shift is capped too: `1 << 63` overflows and would remove the delay.
                  backoff: { .seconds(Double(min(1 << min($0 - 1, 5), 30)) + .random(in: 0...1)) },
                  now: Date.init,
                  reachability: NWPathReachability())
    }

    init(connector: any WebSocketConnecting,
         backoff: @escaping @Sendable (Int) -> Duration,
         now: @escaping @Sendable () -> Date,
         reachability: any NetworkReachability) {
        self.connector = connector
        self.backoff = backoff
        self.now = now
        self.reachability = reachability
    }

    // swiftlint:disable:next cyclomatic_complexity - one reconnect loop reads better in one place than split
    public func events(interval: CandleInterval) -> AsyncStream<MarketEvent> {
        let urls = [BinanceConfig.Host.stream, BinanceConfig.Host.streamMirror]
            .map { BinanceConfig.streamURL(interval: interval, host: $0) }
        return AsyncStream { continuation in
            let task = Task { [connector, backoff, now, reachability] in
                var attempt = 0
                var hostIndex = 0   // stays on the host that last worked
                while !Task.isCancelled {
                    if !reachability.isOnline {
                        continuation.yield(.connection(.offline))
                        await reachability.waitUntilOnline()   // reconnect the moment the path returns
                        if Task.isCancelled { break }
                    }
                    continuation.yield(.connection(attempt == 0 ? .connecting : .reconnecting(attempt: attempt)))
                    let socket = connector.connect(to: urls[hostIndex])
                    var isShuttingDown = false
                    var isConnected = false
                    do {
                        while !Task.isCancelled {
                            let text = try await socket.receive()
                            // URLSession has no "opened" callback here; the first message proves the socket is live.
                            if !isConnected {
                                isConnected = true
                                attempt = 0
                                continuation.yield(.connection(.connected))
                            }
                            // Binance warns before maintenance and its 24 h cut-off; reconnect now, without backoff.
                            if text.contains(#""e":"serverShutdown""#) { isShuttingDown = true; break }
                            if let event = StreamEventDTO.event(from: text, receivedAt: now()) {
                                continuation.yield(event)
                            }
                        }
                    } catch {
                        // Socket dropped: fall through to reconnect.
                    }
                    socket.cancel()
                    if Task.isCancelled { break }
                    if isShuttingDown { continue }
                    // Never got a message from this host (blocked or down): try the other one next.
                    if !isConnected { hostIndex = (hostIndex + 1) % urls.count }
                    attempt += 1
                    // Offline: skip the backoff; the check above waits for the network instead.
                    if reachability.isOnline { try? await Task.sleep(for: backoff(attempt)) }
                }
                continuation.yield(.connection(.disconnected))
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
