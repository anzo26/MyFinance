import SwiftUI

extension GoalColor {
    var color: Color {
        switch self {
        case .blue: return .blue
        case .teal: return .teal
        case .green: return .green
        case .orange: return .orange
        case .purple: return .purple
        case .pink: return .pink
        }
    }
}

extension FinancialGoal {
    var displayColor: Color {
        color.color
    }
}
