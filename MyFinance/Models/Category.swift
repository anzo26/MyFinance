import Foundation
import SwiftData

enum CategoryType: String, Codable, CaseIterable, Identifiable {
    case expense
    case income

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expense: "Odhodek"
        case .income: "Prihodek"
        }
    }
}

enum CategoryColor: String, Codable, CaseIterable, Identifiable {
    case orange
    case purple
    case blue
    case indigo
    case pink
    case mint
    case cyan
    case green
    case teal
    case yellow
    case slate

    var id: String { rawValue }

    var title: String {
        switch self {
        case .orange: "Oranžna"
        case .purple: "Vijolična"
        case .blue: "Modra"
        case .indigo: "Indigo"
        case .pink: "Roza"
        case .mint: "Mint"
        case .cyan: "Cian"
        case .green: "Zelena"
        case .teal: "Turkizna"
        case .yellow: "Rumena"
        case .slate: "Nevtralna"
        }
    }


    static func suggested(
        for name: String,
        type: CategoryType,
        sortOrder: Int
    ) -> CategoryColor {
        let normalizedName = name
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()

        let knownExpenseColors: [String: CategoryColor] = [
            "hrana": .orange,
            "stanovanje": .purple,
            "prevoz": .blue,
            "zabava": .indigo,
            "zdravje": .mint,
            "nakupi": .pink,
            "narocnine": .cyan,
            "izobrazevanje": .yellow,
            "investicije": .teal,
            "drugo": .slate
        ]

        let knownIncomeColors: [String: CategoryColor] = [
            "placa": .green,
            "bonus": .teal,
            "obresti": .cyan,
            "drugo": .green
        ]

        if type == .expense, let known = knownExpenseColors[normalizedName] {
            return known
        }
        if type == .income, let known = knownIncomeColors[normalizedName] {
            return known
        }

        let expensePalette: [CategoryColor] = [
            .orange, .purple, .blue, .pink, .indigo, .mint, .cyan, .yellow, .teal
        ]
        let incomePalette: [CategoryColor] = [.green, .teal, .mint, .cyan]
        let palette = type == .income ? incomePalette : expensePalette
        return palette[abs(sortOrder) % palette.count]
    }
}

@Model
final class Category: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var icon: String
    var typeRawValue: String
    var sortOrder: Int
    var isArchived: Bool
    // Optional so existing SwiftData stores can migrate without losing categories.
    var colorKey: String?

    init(
        id: UUID = UUID(),
        name: String,
        icon: String,
        type: CategoryType,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        colorKey: String? = nil
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.typeRawValue = type.rawValue
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.colorKey = colorKey
    }

    var type: CategoryType {
        get { CategoryType(rawValue: typeRawValue) ?? .expense }
        set { typeRawValue = newValue.rawValue }
    }

    var categoryColor: CategoryColor {
        if let colorKey, let storedColor = CategoryColor(rawValue: colorKey) {
            return storedColor
        }
        return CategoryColor.suggested(for: name, type: type, sortOrder: sortOrder)
    }

}
