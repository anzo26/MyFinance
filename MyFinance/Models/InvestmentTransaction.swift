import Foundation
import SwiftData

enum InvestmentTransactionType: String, Codable, CaseIterable, Identifiable {
    case buy
    case sell

    var id: String { rawValue }

    var title: String {
        switch self {
        case .buy: return "Nakup"
        case .sell: return "Prodaja"
        }
    }

    var systemImage: String {
        switch self {
        case .buy: return "arrow.down.left"
        case .sell: return "arrow.up.right"
        }
    }
}

enum InvestmentSettlementMode: String, Codable, CaseIterable, Identifiable {
    case external
    case cashAccount

    var id: String { rawValue }

    var title: String {
        switch self {
        case .external: return "Brez vpliva na račun"
        case .cashAccount: return "Prek investicijskega računa"
        }
    }
}

/// A buy or sell that changes a `Holding` position.
///
/// Quantity and cost basis are derived from this audit trail. When a trade is
/// settled through an investment account, the transaction stores that account
/// directly so changing the holding's default broker later never rewrites
/// historical cash balances. Legacy V6 transactions have no settlement mode
/// and therefore remain external (no cash impact) after automatic migration.
@Model
final class InvestmentTransaction: Identifiable {
    @Attribute(.unique) var id: UUID
    var typeRawValue: String
    var quantity: Decimal
    var pricePerUnit: Decimal
    var fee: Decimal
    var date: Date
    var note: String
    var createdAt: Date
    var updatedAt: Date

    /// Optional for additive migration from V6. `nil` means legacy/external.
    var settlementModeRawValue: String?

    var holding: Holding?
    @Relationship(deleteRule: .nullify) var account: Account?

    init(
        id: UUID = UUID(),
        type: InvestmentTransactionType,
        quantity: Decimal,
        pricePerUnit: Decimal,
        fee: Decimal = 0,
        date: Date = .now,
        note: String = "",
        holding: Holding? = nil,
        settlementMode: InvestmentSettlementMode = .external,
        account: Account? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.typeRawValue = type.rawValue
        self.quantity = quantity.magnitude
        self.pricePerUnit = pricePerUnit.magnitude
        self.fee = fee.magnitude
        self.date = date
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.holding = holding
        self.settlementModeRawValue = settlementMode.rawValue
        self.account = settlementMode == .cashAccount ? account : nil
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: InvestmentTransactionType {
        get { InvestmentTransactionType(rawValue: typeRawValue) ?? .buy }
        set { typeRawValue = newValue.rawValue }
    }

    var settlementMode: InvestmentSettlementMode {
        get { InvestmentSettlementMode(rawValue: settlementModeRawValue ?? "") ?? .external }
        set {
            settlementModeRawValue = newValue.rawValue
            if newValue == .external { account = nil }
        }
    }

    var grossAmount: Decimal {
        quantity * pricePerUnit
    }

    var cashAmount: Decimal {
        switch type {
        case .buy:
            return grossAmount + fee
        case .sell:
            return grossAmount - fee
        }
    }

    var affectsAccountBalance: Bool {
        settlementMode == .cashAccount && account != nil
    }

    /// Signed movement on the settlement account: buys consume cash, sells add cash.
    var accountCashImpact: Decimal {
        guard affectsAccountBalance else { return 0 }
        switch type {
        case .buy: return -cashAmount
        case .sell: return cashAmount
        }
    }
}
