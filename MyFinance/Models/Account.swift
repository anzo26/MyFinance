import Foundation
import SwiftData

enum AccountType: String, Codable, CaseIterable, Identifiable {
    case checking
    case savings
    case cash
    case investments
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .checking: "TRR"
        case .savings: "Varčevanje"
        case .cash: "Gotovina"
        case .investments: "Investicije"
        case .other: "Drugo"
        }
    }

    var systemImage: String {
        switch self {
        case .checking: "creditcard"
        case .savings: "banknote"
        case .cash: "wallet.bifold"
        case .investments: "chart.line.uptrend.xyaxis"
        case .other: "square.grid.2x2"
        }
    }
}

@Model
final class Account: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var typeRawValue: String
    var currencyCode: String
    var openingBalance: Decimal
    var createdAt: Date
    var sortOrder: Int
    var isArchived: Bool

    init(
        id: UUID = UUID(),
        name: String,
        type: AccountType,
        currencyCode: String = "EUR",
        openingBalance: Decimal = 0,
        createdAt: Date = .now,
        sortOrder: Int = 0,
        isArchived: Bool = false
    ) {
        self.id = id
        self.name = name
        self.typeRawValue = type.rawValue
        self.currencyCode = currencyCode
        self.openingBalance = openingBalance
        self.createdAt = createdAt
        self.sortOrder = sortOrder
        self.isArchived = isArchived
    }

    var type: AccountType {
        get { AccountType(rawValue: typeRawValue) ?? .other }
        set { typeRawValue = newValue.rawValue }
    }
}
