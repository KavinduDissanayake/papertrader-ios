//
//  MockHTTPClient.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Scriptable HTTPClient: returns a queued result per request and records
//  every URL it was asked for, so tests can assert host fallback order.
//

import Foundation
@testable import Data

final class MockHTTPClient: HTTPClient, @unchecked Sendable {

    enum Scripted {
        case success(Data, status: Int = 200)
        case failure(HTTPError)
    }

    private let lock = NSLock()
    private var queue: [Scripted]
    private(set) var requestedURLs: [URL] = []

    init(_ script: [Scripted]) { self.queue = script }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let next: Scripted? = lock.withLock {
            requestedURLs.append(request.url!)
            return queue.isEmpty ? nil : queue.removeFirst()
        }
        guard let next else { throw HTTPError.transport("no scripted response") }
        switch next {
        case .success(let data, let status):
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            return (data, response)
        case .failure(let error):
            throw error
        }
    }
}
