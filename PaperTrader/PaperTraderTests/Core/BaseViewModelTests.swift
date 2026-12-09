//
//  BaseViewModelTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Verifies the action lifecycle of BaseViewModel: loading flags, typed
//  success, stored errors, cancellation, and stream binding.
//

import Foundation
import Testing
@testable import PaperTrader

@MainActor
@Suite("BaseViewModel")
struct BaseViewModelTests {

    nonisolated enum TestAction: ActionIdType { case load, stream }

    /// Minimal subclass that records hook calls.
    final class TestViewModel: BaseViewModel<TestAction> {
        var statusLog: [(TestAction, Bool)] = []
        override func onStatusUpdate(_ actionId: TestAction, isLoading: Bool) {
            statusLog.append((actionId, isLoading))
        }
    }

    struct TestError: Error, Equatable {}

    // MARK: - dispatch

    @Test("success delivers typed result and clears loading")
    func dispatchSuccess() async {
        let vm = TestViewModel()
        var received: Int?

        vm.dispatch(.load, work: { 42 }, onSuccess: { received = $0 })
        #expect(vm.isLoading(for: .load) == true)

        await waitUntil { !vm.isLoading(for: .load) }

        #expect(received == 42)
        #expect(vm.error(for: .load) == nil)
        #expect(vm.isAnyLoading == false)
        #expect(vm.statusLog.map(\.1) == [true, false])
    }

    @Test("failure stores the error and calls onFailure")
    func dispatchFailure() async {
        let vm = TestViewModel()
        var failed: Error?

        vm.dispatch(.load,
                    work: { () async throws -> Int in throw TestError() },
                    onSuccess: { _ in Issue.record("should not succeed") },
                    onFailure: { failed = $0 })

        await waitUntil { !vm.isLoading(for: .load) }

        #expect(failed is TestError)
        #expect(vm.error(for: .load) is TestError)
    }

    @Test("re-dispatch clears the previous error")
    func redispatchClearsError() async {
        let vm = TestViewModel()
        vm.dispatch(.load, work: { () async throws -> Int in throw TestError() }, onSuccess: { _ in })
        await waitUntil { !vm.isLoading(for: .load) }
        #expect(vm.error(for: .load) != nil)

        vm.dispatch(.load, work: { 1 }, onSuccess: { _ in })
        #expect(vm.error(for: .load) == nil)
        await waitUntil { !vm.isLoading(for: .load) }
    }

    @Test("cancel stops the work and does not record an error")
    func cancelDispatch() async {
        let vm = TestViewModel()
        var succeeded = false

        vm.dispatch(.load, work: {
            try await Task.sleep(for: .seconds(5))
            return 1
        }, onSuccess: { _ in succeeded = true })

        vm.cancel(.load)
        try? await Task.sleep(for: .milliseconds(50))

        #expect(succeeded == false)
        #expect(vm.isLoading(for: .load) == false)
        #expect(vm.error(for: .load) == nil)
    }

    @Test("re-dispatch while running keeps the NEW task's loading state")
    func redispatchWhileRunning() async {
        let vm = TestViewModel()
        var results: [Int] = []
        vm.dispatch(.load, work: { try await Task.sleep(for: .milliseconds(200)); return 1 },
                    onSuccess: { results.append($0) })
        vm.dispatch(.load, work: { try await Task.sleep(for: .milliseconds(100)); return 2 },
                    onSuccess: { results.append($0) })

        try? await Task.sleep(for: .milliseconds(30))       // first task has been cancelled by now
        #expect(vm.isLoading(for: .load) == true)            // second one is still running

        await waitUntil { !vm.isLoading(for: .load) }
        #expect(results == [2])                              // only the latest result is delivered
    }

    // MARK: - bind

    @Test("bind delivers every element and stops loading after the first")
    func bindStream() async {
        let vm = TestViewModel()
        var received: [Int] = []

        vm.bind(.stream, stream: {
            AsyncStream { continuation in
                continuation.yield(1)
                continuation.yield(2)
                continuation.yield(3)
                continuation.finish()
            }
        }, onElement: { received.append($0) })

        await waitUntil { received.count == 3 }

        #expect(received == [1, 2, 3])
        #expect(vm.isLoading(for: .stream) == false)
    }

    @Test("cancelAll tears down a running stream")
    func cancelAllStream() async {
        let vm = TestViewModel()
        var count = 0

        vm.bind(.stream, stream: {
            AsyncStream { continuation in
                let task = Task {
                    while !Task.isCancelled {
                        continuation.yield(1)
                        try? await Task.sleep(for: .milliseconds(10))
                    }
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }, onElement: { _ in count += 1 })

        await waitUntil { count >= 2 }
        vm.cancelAll()
        let snapshot = count
        try? await Task.sleep(for: .milliseconds(60))

        #expect(count == snapshot)          // nothing delivered after cancel
        #expect(vm.isAnyLoading == false)
    }

    // MARK: - Helper

    /// Polls `condition` on the main actor until true or ~2 s timeout.
    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("timed out waiting for condition")
    }
}
