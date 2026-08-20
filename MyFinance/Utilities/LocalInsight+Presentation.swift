import SwiftUI

extension LocalInsightTone {
    var color: Color {
        switch self {
        case .positive:
            return .green
        case .attention:
            return .orange
        case .negative:
            return .red
        case .informational:
            return .teal
        case .neutral:
            return .secondary
        }
    }
}

extension LocalInsight {
    var displayColor: Color {
        tone.color
    }
}
