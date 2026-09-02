import Foundation
import SwiftData

enum LiabilityType: String, Codable, CaseIterable, Identifiable {
    case mortgage
    case personalLoan
    case vehicleLoan
    case creditCard
    case tax
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mortgage:
            return "Stanovanjski kredit"
        case .personalLoan:
            return "Osebni kredit"
        case .vehicleLoan:
            return "Kredit za vozilo"
        case .creditCard:
            return "Kreditna kartica"
        case .tax:
            return "Davčna obveznost"
        case .other:
            return "Drugo"
        }
    }

    var systemImage: String {
        switch self {
        case .mortgage:
            return "house.lodge"
        case .personalLoan:
            return "banknote"
        case .vehicleLoan:
            return "car"
        case .creditCard:
            return "creditcard"
        case .tax:
            return "doc.text"
        case .other:
            return "minus.circle"
        }
    }
}

/// A manually maintained debt or other financial obligation.
/// Amounts are stored as positive magnitudes; the liability type determines
/// that the value is subtracted in wealth calculations.
@Model
final class Liability: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var typeRawValue: String
    var currentBalance: Decimal
    var originalAmount: Decimal?
    var interestRate: Decimal?
    var monthlyPayment: Decimal?
    var startDate: Date?
    var maturityDate: Date?
    var balanceDate: Date
    var currencyCode: String
    var note: String
    var isIncludedInNetWorth: Bool
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        type: LiabilityType,
        currentBalance: Decimal,
        originalAmount: Decimal? = nil,
        interestRate: Decimal? = nil,
        monthlyPayment: Decimal? = nil,
        startDate: Date? = nil,
        maturityDate: Date? = nil,
        balanceDate: Date = .now,
        currencyCode: String = "EUR",
        note: String = "",
        isIncludedInNetWorth: Bool = true,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.typeRawValue = type.rawValue
        self.currentBalance = currentBalance.magnitude
        self.originalAmount = originalAmount?.magnitude
        self.interestRate = interestRate?.magnitude
        self.monthlyPayment = monthlyPayment?.magnitude
        self.startDate = startDate
        self.maturityDate = maturityDate
        self.balanceDate = balanceDate
        self.currencyCode = Self.normalizedCurrencyCode(currencyCode)
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isIncludedInNetWorth = isIncludedInNetWorth
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: LiabilityType {
        get { LiabilityType(rawValue: typeRawValue) ?? .other }
        set { typeRawValue = newValue.rawValue }
    }

    private static func normalizedCurrencyCode(_ value: String) -> String {
        let normalized = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        return normalized.isEmpty ? "EUR" : normalized
    }
}
