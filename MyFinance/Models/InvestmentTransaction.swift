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

/// A buy or sell that changes a `Holding` position.
///
/// Amounts are represented by quantity, price per unit and an optional fee.
/// Cash movement in a linked investment account is intentionally not generated
/// as an income/expense transaction, because that would distort cash-flow
/// analytics. In this milestone the linked account is organizational and its
/// balance should represent cash only.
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

    var holding: Holding?

    init(
        id: UUID = UUID(),
        type: InvestmentTransactionType,
        quantity: Decimal,
        pricePerUnit: Decimal,
        fee: Decimal = 0,
        date: Date = .now,
        note: String = "",
        holding: Holding? = nil,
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
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: InvestmentTransactionType {
        get { InvestmentTransactionType(rawValue: typeRawValue) ?? .buy }
        set { typeRawValue = newValue.rawValue }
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
}
