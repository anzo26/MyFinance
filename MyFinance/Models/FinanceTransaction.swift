import Foundation
import SwiftData

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case expense
    case income
    case transfer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expense: "Odhodek"
        case .income: "Prihodek"
        case .transfer: "Prenos"
        }
    }

    var systemImage: String {
        switch self {
        case .expense: "arrow.up.right"
        case .income: "arrow.down.left"
        case .transfer: "arrow.left.arrow.right"
        }
    }
}

@Model
final class FinanceTransaction: Identifiable {
    @Attribute(.unique) var id: UUID
    var typeRawValue: String
    var amount: Decimal
    var date: Date
    var note: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify) var account: Account?
    @Relationship(deleteRule: .nullify) var transferAccount: Account?
    @Relationship(deleteRule: .nullify) var category: Category?

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Decimal,
        date: Date = .now,
        note: String = "",
        account: Account? = nil,
        transferAccount: Account? = nil,
        category: Category? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.typeRawValue = type.rawValue
        self.amount = amount.magnitude
        self.date = date
        self.note = note
        self.account = account
        self.transferAccount = transferAccount
        self.category = category
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: TransactionType {
        get { TransactionType(rawValue: typeRawValue) ?? .expense }
        set { typeRawValue = newValue.rawValue }
    }
}
