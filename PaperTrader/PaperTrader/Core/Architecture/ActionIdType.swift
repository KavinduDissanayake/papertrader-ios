//
//  ActionIdType.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Identifies one async action a ViewModel can perform (e.g. `.loadCandles`,
//  `.executeBuy`). Each feature declares its own enum conforming to this
//  protocol, which gives per-action loading and error state for free.
//

import Foundation

/// A feature-scoped identifier for an asynchronous ViewModel action.
///
/// Conforming enums are `Hashable` so they can key dictionaries, and
/// `Sendable` so they can cross actor boundaries inside `Task`s.
public protocol ActionIdType: Hashable, Sendable {}
