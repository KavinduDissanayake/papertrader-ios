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

    public init(session: URLSession = .shared) {
        self.init(connector: URLSessionWebSocketConnector(session: session),
                  backoff: { .seconds(min(1 << ($0 - 1), 30)) },   // 1, 2, 4 … capped at 30 s
                  now: Date.init)
    }

    init(connector: any WebSocketConnecting,
         backoff: @escaping @Sendable (Int) -> Duration,
         now: @escaping @Sendable () -> Date) {
        self.connector = connector
        self.backoff = backoff
        self.now = now
    }

    // shortcut: no NWPathMonitor, so `.offline` is never emitted; drops show as `.reconnecting`. Add it when the UI needs an offline banner.
    public func events(interval: CandleInterval) -> AsyncStream<MarketEvent> {
        let url = BinanceConfig.streamURL(interval: interval)
        return AsyncStream { continuation in
            let task = Task { [connector, backoff, now] in
                var attempt = 0
                while !Task.isCancelled {
                    continuation.yield(.connection(attempt == 0 ? .connecting : .reconnecting(attempt: attempt)))
                    let socket = connector.connect(to: url)
                    do {
                        var isConnected = false
                        while !Task.isCancelled {
                            let text = try await socket.receive()
                            // URLSession has no "opened" callback here; the first message proves the socket is live.
                            if !isConnected {
                                isConnected = true
                                attempt = 0
                                continuation.yield(.connection(.connected))
                            }
                            if let event = StreamEventDTO.event(from: text, receivedAt: now()) {
                                continuation.yield(event)
                            }
                        }
                    } catch {
                        // Socket dropped: fall through to reconnect.
                    }
                    socket.cancel()
                    if Task.isCancelled { break }
                    attempt += 1
                    try? await Task.sleep(for: backoff(attempt))
                }
                continuation.yield(.connection(.disconnected))
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
