//
//  BaseViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Design note — Action-driven MVVM (unidirectional data flow)
//  ------------------------------------------------------------
//  Every async operation a screen performs is identified by an `ActionId`.
//  `dispatch` runs the work and automatically tracks, per action:
//    • isLoading(for:)  → spinners / disabled buttons
//    • error(for:)      → inline error messages
//  Subclasses never write loading/error bookkeeping themselves; they only
//  provide the work closure and a typed success handler.
//
//  Why not a global Redux store? A single reducer would re-run on every
//  WebSocket tick and fan out to every subscriber. Feature-scoped ViewModels
//  keep the live price path cheap (KISS) while still being unidirectional.
//
//  Why typed `onSuccess` instead of `Any` casting? The result flows into the
//  handler with its real type, so adding an action never grows a central
//  `switch` with `as?` casts (Open/Closed, type safety).
//

import Foundation
import Observation

@MainActor
@Observable
class BaseViewModel<ActionId: ActionIdType> {

    // MARK: - Observable state

    /// Loading flag per action. `isLoading(for:)` is the public accessor.
    private(set) var loadingStates: [ActionId: Bool] = [:]

    /// Last error per action, cleared when the action is dispatched again.
    private(set) var errors: [ActionId: Error] = [:]

    // MARK: - Running work

    /// In-flight task per action, so a repeat dispatch cancels the previous one
    /// and `cancelAll()` can tear everything down when the screen disappears.
    @ObservationIgnored
    private var tasks: [ActionId: Task<Void, Never>] = [:]

    init() {}

    // MARK: - Queries

    func isLoading(for actionId: ActionId) -> Bool {
        loadingStates[actionId] ?? false
    }

    func error(for actionId: ActionId) -> Error? {
        errors[actionId]
    }

    /// `true` while any action is running — handy for a screen-level loader.
    var isAnyLoading: Bool {
        loadingStates.values.contains(true)
    }

    // MARK: - Dispatch

    /// Runs `work` for `actionId`, tracking loading and error state.
    ///
    /// - Parameters:
    ///   - actionId: Which action this is. A new dispatch of the same id
    ///               cancels the previous in-flight one.
    ///   - work:     The async operation (usually a use case call).
    ///   - onSuccess: Receives the typed result on the main actor.
    ///   - onFailure: Optional extra handling; the error is stored regardless.
    func dispatch<T: Sendable>(
        _ actionId: ActionId,
        work: @escaping @Sendable () async throws -> T,
        onSuccess: @MainActor @escaping (T) -> Void,
        onFailure: (@MainActor (Error) -> Void)? = nil
    ) {
        tasks[actionId]?.cancel()
        setLoading(true, for: actionId)
        errors[actionId] = nil

        tasks[actionId] = Task { [weak self] in
            do {
                let result = try await work()
                guard !Task.isCancelled else { return }
                self?.onActionSucceeded(actionId)
                onSuccess(result)
            } catch is CancellationError {
                // Cancelled on purpose (screen left / re-dispatched): not an error.
                // Return WITHOUT touching state: a newer dispatch of the same action
                // may already own `tasks[actionId]` and its loading flag.
                return
            } catch {
                guard !Task.isCancelled else { return }
                self?.onActionFailed(actionId, error: error)
                onFailure?(error)
            }
            self?.setLoading(false, for: actionId)
            self?.tasks[actionId] = nil
        }
    }

    // MARK: - Streams

    /// Binds a long-lived `AsyncStream` (e.g. live prices) to `actionId`.
    ///
    /// Unlike `dispatch`, the action stays "loading" only until the first
    /// element arrives, then `onElement` is called for every value on the
    /// main actor. The stream is cancelled by `cancel(actionId)` /
    /// `cancelAll()`, or automatically when re-bound.
    func bind<T: Sendable>(
        _ actionId: ActionId,
        stream: @escaping @Sendable () -> AsyncStream<T>,
        onElement: @MainActor @escaping (T) -> Void,
        onFinish: (@MainActor () -> Void)? = nil
    ) {
        tasks[actionId]?.cancel()
        setLoading(true, for: actionId)
        errors[actionId] = nil

        tasks[actionId] = Task { [weak self] in
            var receivedFirst = false
            for await element in stream() {
                guard !Task.isCancelled else { break }
                if !receivedFirst {
                    receivedFirst = true
                    self?.setLoading(false, for: actionId)
                }
                onElement(element)
            }
            guard !Task.isCancelled else { return }
            self?.setLoading(false, for: actionId)
            self?.tasks[actionId] = nil
            onFinish?()
        }
    }

    // MARK: - Lifecycle

    /// Cancels every in-flight action. Call from `onDisappear` / `deinit`.
    func cancelAll() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
        loadingStates.removeAll()
    }

    /// Cancels one action (e.g. stop a stream when the user changes interval).
    func cancel(_ actionId: ActionId) {
        tasks[actionId]?.cancel()
        tasks[actionId] = nil
        loadingStates[actionId] = false
    }

    // MARK: - Hooks (override in subclasses for logging / analytics)

    /// Called when an action starts or stops loading.
    func onStatusUpdate(_ actionId: ActionId, isLoading: Bool) {}

    /// Called after a successful action, before `onSuccess`.
    func onActionSucceeded(_ actionId: ActionId) {}

    /// Called after a failed action; the error is already stored.
    func onActionFailed(_ actionId: ActionId, error: Error) {
        errors[actionId] = error
    }

    // MARK: - Private

    private func setLoading(_ loading: Bool, for actionId: ActionId) {
        loadingStates[actionId] = loading
        onStatusUpdate(actionId, isLoading: loading)
    }
}
