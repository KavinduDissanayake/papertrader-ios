//
//  PersistenceActor+SharedStore.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Where the ledger lives so the widget extension can read it: the App Group
//  container shared by the app and its extensions.
//

import Foundation

public extension PersistenceActor {

    /// Must match `com.apple.security.application-groups` in both entitlements files.
    static let appGroupID = "group.com.kdmobileapps.PaperTrader"

    /// Ledger file in the App Group container; `nil` when the group is not available to this process.
    static var sharedStoreURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appending(path: "PaperTrader.store")
    }
}
