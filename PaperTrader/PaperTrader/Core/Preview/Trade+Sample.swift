//
//  Trade+Sample.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Preview-only sample data.
//

#if DEBUG
import Foundation
import Domain

extension Trade {
    static func sample(_ side: OrderSide = .buy) -> Trade {
        Trade(side: side, price: 97_412.5, btcAmount: 0.02566, usdAmount: 2_500,
              executedAt: .now, walletAfter: Wallet(usd: 7_500, btc: 0.02566))
    }
}
#endif
