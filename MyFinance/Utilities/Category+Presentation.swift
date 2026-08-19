import SwiftUI

extension CategoryColor {
    var color: Color {
        switch self {
        case .orange: return Color.orange
        case .purple: return Color.purple
        case .blue: return Color.blue
        case .indigo: return Color.indigo
        case .pink: return Color.pink
        case .mint: return Color.mint
        case .cyan: return Color.cyan
        case .green: return Color.green
        case .teal: return Color.teal
        case .yellow: return Color.yellow
        case .slate: return Color.gray
        }
    }
}

extension Category {
    var displayColor: Color {
        categoryColor.color
    }
}

extension AccountType {
    var displayColor: Color {
        switch self {
        case .checking: return Color.blue
        case .savings: return Color.teal
        case .cash: return Color.orange
        case .investments: return Color.purple
        case .other: return Color.gray
        }
    }
}

extension Account {
    var displayColor: Color {
        type.displayColor
    }
}
