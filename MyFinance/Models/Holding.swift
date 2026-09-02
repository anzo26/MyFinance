import Foundation
import SwiftData

enum HoldingType: String, Codable, CaseIterable, Identifiable {
    case stock
    case etf
    case crypto
    case fund
    case bond
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stock: return "Delnica"
        case .etf: return "ETF"
        case .crypto: return "Kriptovaluta"
        case .fund: return "Sklad"
        case .bond: return "Obveznica"
        case .other: return "Drugo"
        }
    }

    var systemImage: String {
        switch self {
        case .stock: return "chart.line.uptrend.xyaxis"
        case .etf: return "chart.pie"
        case .crypto: return "bitcoinsign.circle"
        case .fund: return "building.columns"
        case .bond: return "doc.text"
        case .other: return "square.grid.2x2"
        }
    }
}

/// A manually priced investment position.
///
/// Quantity and cost basis are never stored directly. They are derived from
/// `InvestmentTransaction` history so buys/sells remain auditable and the
/// portfolio can support richer analytics later without migrating summary data.
@Model
final class Holding: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var symbol: String
    var typeRawValue: String
    var currentPrice: Decimal
    var priceUpdatedAt: Date
    var currencyCode: String
    var note: String
    var isIncludedInNetWorth: Bool
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify) var account: Account?
    @Relationship(deleteRule: .cascade, inverse: \InvestmentTransaction.holding)
    var investmentTransactions: [InvestmentTransaction] = []

    init(
        id: UUID = UUID(),
        name: String,
        symbol: String = "",
        type: HoldingType,
        currentPrice: Decimal,
        priceUpdatedAt: Date = .now,
        currencyCode: String = "EUR",
        account: Account? = nil,
        note: String = "",
        isIncludedInNetWorth: Bool = true,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.symbol = Self.normalizedSymbol(symbol)
        self.typeRawValue = type.rawValue
        self.currentPrice = currentPrice.magnitude
        self.priceUpdatedAt = priceUpdatedAt
        self.currencyCode = Self.normalizedCurrencyCode(currencyCode)
        self.account = account
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isIncludedInNetWorth = isIncludedInNetWorth
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: HoldingType {
        get { HoldingType(rawValue: typeRawValue) ?? .other }
        set { typeRawValue = newValue.rawValue }
    }

    var displayName: String {
        symbol.isEmpty ? name : "\(symbol) · \(name)"
    }

    private static func normalizedSymbol(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    private static func normalizedCurrencyCode(_ value: String) -> String {
        let normalized = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        return normalized.isEmpty ? "EUR" : normalized
    }
}
