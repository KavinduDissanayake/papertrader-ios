//
//  Data.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Entry point of the Data module.
//
//  Rules for this module:
//  - Implements the repository protocols declared in `Domain`.
//  - Owns all I/O: Binance REST, Binance WebSocket, SwiftData persistence.
//  - Must NOT import SwiftUI or DesignSystem.
//

import Foundation
import Domain

/// Namespace marker for the Data module. Intentionally empty.
public enum DataModule {}
