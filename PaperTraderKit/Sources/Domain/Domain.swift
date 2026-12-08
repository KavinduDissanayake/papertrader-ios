//
//  Domain.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Entry point of the Domain module.
//
//  Rules for this module:
//  - Pure Swift. Only `Foundation` may be imported here.
//  - No SwiftUI, no SwiftData, no URLSession. Those live in Data / DesignSystem.
//  - Contains: value models, repository protocols, use cases, TradingEngine.
//
//  Keeping Domain framework-free makes it 100% unit-testable and is the
//  layer that could be shared with other platforms (e.g. a KMP module).
//

import Foundation

/// Namespace marker for the Domain module. Intentionally empty.
public enum DomainModule {}
