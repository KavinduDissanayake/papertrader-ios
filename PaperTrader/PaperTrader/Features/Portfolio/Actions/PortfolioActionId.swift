//
//  PortfolioActionId.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation

nonisolated enum PortfolioActionId: ActionIdType {
    case loadWallet
    case reset
    case startLiveActivity
    case stopLiveActivity
    case trackLiveActivity
}
