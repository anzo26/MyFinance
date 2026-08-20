import Foundation
import SwiftData

enum GoalTrackingMode: String, Codable, CaseIterable, Identifiable {
    case manual
    case accountBalance

    var id: String { rawValue }

    var title: String {
        switch self {
        case .manual:
            return "Ročno"
        case .accountBalance:
            return "Stanje računa"
        }
    }

    var systemImage: String {
        switch self {
        case .manual:
            return "hand.tap"
        case .accountBalance:
            return "wallet.bifold"
        }
    }

    var explanation: String {
        switch self {
        case .manual:
            return "Napredek posodabljaš sam. Primerno, če za cilj nimaš ločenega računa."
        case .accountBalance:
            return "Napredek se samodejno izračuna iz trenutnega stanja izbranega računa. Najbolj natančno je, če je račun namenjen temu cilju."
        }
    }
}

enum GoalColor: String, Codable, CaseIterable, Identifiable {
    case blue
    case teal
    case green
    case orange
    case purple
    case pink

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blue: return "Modra"
        case .teal: return "Turkizna"
        case .green: return "Zelena"
        case .orange: return "Oranžna"
        case .purple: return "Vijolična"
        case .pink: return "Roza"
        }
    }
}

@Model
final class FinancialGoal: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var icon: String
    var colorRawValue: String
    var targetAmount: Decimal
    var manualCurrentAmount: Decimal
    var currencyCode: String
    var trackingModeRawValue: String
    var targetDate: Date?
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify) var linkedAccount: Account?

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "target",
        color: GoalColor = .teal,
        targetAmount: Decimal,
        manualCurrentAmount: Decimal = 0,
        currencyCode: String = "EUR",
        trackingMode: GoalTrackingMode = .manual,
        targetDate: Date? = nil,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        linkedAccount: Account? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.icon = icon
        self.colorRawValue = color.rawValue
        self.targetAmount = targetAmount.magnitude
        self.manualCurrentAmount = manualCurrentAmount.magnitude
        self.currencyCode = currencyCode
        self.trackingModeRawValue = trackingMode.rawValue
        self.targetDate = targetDate
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.linkedAccount = trackingMode == .accountBalance ? linkedAccount : nil
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var color: GoalColor {
        get { GoalColor(rawValue: colorRawValue) ?? .teal }
        set { colorRawValue = newValue.rawValue }
    }

    var trackingMode: GoalTrackingMode {
        get { GoalTrackingMode(rawValue: trackingModeRawValue) ?? .manual }
        set {
            trackingModeRawValue = newValue.rawValue
            if newValue == .manual {
                linkedAccount = nil
            }
        }
    }
}
