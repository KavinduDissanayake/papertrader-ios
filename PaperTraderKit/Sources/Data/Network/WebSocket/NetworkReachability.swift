//
//  NetworkReachability.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Tells the price stream whether the device has a network path, so it can
//  show "Offline" instead of retrying blindly, and reconnect the moment the
//  path comes back instead of waiting out a backoff timer.
//

import Foundation
import Network

protocol NetworkReachability: Sendable {
    var isOnline: Bool { get }
    /// Returns as soon as the device is online (immediately if it already is).
    func waitUntilOnline() async
}

final class NWPathReachability: NetworkReachability, @unchecked Sendable {

    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private var online = true
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init() {
        monitor.pathUpdateHandler = { [weak self] path in self?.update(online: path.status == .satisfied) }
        monitor.start(queue: DispatchQueue(label: "PaperTrader.reachability"))
    }

    deinit { monitor.cancel() }

    var isOnline: Bool { lock.withLock { online } }

    // shortcut: a waiter is not woken by task cancellation, only when the path returns; fine for one app-lifetime stream.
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

    private func update(online isOnline: Bool) {
        let ready: [CheckedContinuation<Void, Never>] = lock.withLock {
            online = isOnline
            guard isOnline else { return [] }
            defer { waiters.removeAll() }
            return waiters
        }
        ready.forEach { $0.resume() }
    }
}
