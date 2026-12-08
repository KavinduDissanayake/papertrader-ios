//
//  MockWebSocketConnector.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Each connect() gets the next scripted list of messages. A socket that is
//  not the last one throws after its messages (a drop); the last one waits
//  until cancelled, like a quiet live socket.
//

import Foundation
@testable import Data

final class MockWebSocketConnector: WebSocketConnecting, @unchecked Sendable {

    private let lock = NSLock()
    private var scripts: [[String]]
    private(set) var connectedURLs: [URL] = []

    init(_ scripts: [[String]]) { self.scripts = scripts }

    func connect(to url: URL) -> any WebSocketConnection {
        lock.lock(); defer { lock.unlock() }
        connectedURLs.append(url)
        let messages = scripts.isEmpty ? [] : scripts.removeFirst()
        return MockConnection(messages: messages, dropsAtEnd: !scripts.isEmpty)
    }
}

private final class MockConnection: WebSocketConnection, @unchecked Sendable {
    private let lock = NSLock()
    private var messages: [String]
    private let dropsAtEnd: Bool

    init(messages: [String], dropsAtEnd: Bool) {
        self.messages = messages
        self.dropsAtEnd = dropsAtEnd
    }

    func receive() async throws -> String {
        let next: String? = lock.withLock { messages.isEmpty ? nil : messages.removeFirst() }
        if let next { return next }
        if dropsAtEnd { throw URLError(.networkConnectionLost) }
        try await Task.sleep(for: .seconds(3600))
        throw CancellationError()
    }

    func cancel() {}
}
