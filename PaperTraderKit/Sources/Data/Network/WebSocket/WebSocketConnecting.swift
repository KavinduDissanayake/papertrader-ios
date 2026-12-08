//
//  WebSocketConnecting.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Thin seam over URLSessionWebSocketTask so the stream logic (reconnects,
//  parsing) can be tested with a scripted socket instead of the network.
//

import Foundation
import Utils

protocol WebSocketConnection: Sendable {
    /// Next text message. Throws when the socket closes or the task is cancelled.
    func receive() async throws -> String
    func cancel()
}

protocol WebSocketConnecting: Sendable {
    func connect(to url: URL) -> any WebSocketConnection
}

struct URLSessionWebSocketConnector: WebSocketConnecting {
    let session: URLSession

    func connect(to url: URL) -> any WebSocketConnection {
        let task = session.webSocketTask(with: url)
        task.resume()
        Log.network("🔌 WebSocket connect \(url.absoluteString)", category: "WebSocket")
        return URLSessionWebSocketConnection(task: task)
    }
}

private struct URLSessionWebSocketConnection: WebSocketConnection, @unchecked Sendable {
    let task: URLSessionWebSocketTask

    func receive() async throws -> String {
        // URLSessionWebSocketTask ignores Swift task cancellation; cancel the socket instead.
        // Messages themselves are not logged: the price stream sends several per second.
        let message: URLSessionWebSocketTask.Message
        do {
            message = try await withTaskCancellationHandler {
                try await task.receive()
            } onCancel: {
                task.cancel(with: .goingAway, reason: nil)
            }
        } catch {
            // A cancel is our own pause (app to background) or a reconnect, not a problem worth a warning.
            if (error as? URLError)?.code != .cancelled {
                Log.warning("WebSocket closed: \(error.localizedDescription)", category: "WebSocket")
            }
            throw error
        }
        switch message {
        case .string(let text): return text
        case .data(let data): return String(bytes: data, encoding: .utf8) ?? ""   // non-UTF-8 frame: parser drops it
        @unknown default: return ""
        }
    }

    func cancel() {
        Log.network("🔌 WebSocket cancel \(task.originalRequest?.url?.absoluteString ?? "")", category: "WebSocket")
        task.cancel(with: .goingAway, reason: nil)
    }
}
