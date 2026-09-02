import Foundation
import SwiftData

enum AssetType: String, Codable, CaseIterable, Identifiable {
    case realEstate
    case vehicle
    case business
    case valuables
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .realEstate:
            return "Nepremičnina"
        case .vehicle:
            return "Vozilo"
        case .business:
            return "Poslovni delež"
        case .valuables:
            return "Dragocenosti"
        case .other:
            return "Drugo"
        }
    }

    var systemImage: String {
        switch self {
        case .realEstate:
            return "house"
        case .vehicle:
            return "car"
        case .business:
            return "building.2"
        case .valuables:
            return "diamond"
        case .other:
            return "shippingbox"
        }
    }
}

/// A manually valued non-account asset.
///
/// Investment positions intentionally do not use this model. They will get a
/// dedicated holding and position-transaction model in the next V2 milestone.
@Model
final class Asset: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var typeRawValue: String
    var currentValue: Decimal
    var purchaseValue: Decimal?
    var purchaseDate: Date?
    var valuationDate: Date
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
        type: AssetType,
        currentValue: Decimal,
        purchaseValue: Decimal? = nil,
        purchaseDate: Date? = nil,
        valuationDate: Date = .now,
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
        self.currentValue = currentValue.magnitude
        self.purchaseValue = purchaseValue?.magnitude
        self.purchaseDate = purchaseDate
        self.valuationDate = valuationDate
        self.currencyCode = Self.normalizedCurrencyCode(currencyCode)
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isIncludedInNetWorth = isIncludedInNetWorth
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: AssetType {
        get { AssetType(rawValue: typeRawValue) ?? .other }
        set { typeRawValue = newValue.rawValue }
    }

    private static func normalizedCurrencyCode(_ value: String) -> String {
        let normalized = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        return normalized.isEmpty ? "EUR" : normalized
    }
}
