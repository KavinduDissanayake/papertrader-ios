//
//  MockReachability.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
@testable import Data

final class MockReachability: NetworkReachability, @unchecked Sendable {

    private let lock = NSLock()
    private var online: Bool
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(online: Bool) { self.online = online }

    var isOnline: Bool { lock.withLock { online } }

    func waitUntilOnline() async {
        await withCheckedContinuation { continuation in
            let resumeNow = lock.withLock {
                if online { return true }
                waiters.append(continuation)
                return false
            }
            if resumeNow { continuation.resume() }
        }
    }

    func goOnline() {
        let ready = lock.withLock { online = true; defer { waiters.removeAll() }; return waiters }
        ready.forEach { $0.resume() }
    }
}
