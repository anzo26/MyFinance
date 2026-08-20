import Foundation

enum LocalInsightKind: String, CaseIterable {
    case dataAvailability
    case spendingTrend
    case cashFlow
    case savingsRate
    case categoryTrend
    case topCategory
    case averageSpending
    case goal
}

enum LocalInsightTone: String {
    case positive
    case attention
    case negative
    case informational
    case neutral
}

struct LocalInsight: Identifiable, Equatable {
    let id: String
    let kind: LocalInsightKind
    let tone: LocalInsightTone
    let icon: String
    let title: String
    let message: String
    let priority: Int
    let containsSensitiveValues: Bool

    init(
        id: String,
        kind: LocalInsightKind,
        tone: LocalInsightTone,
        icon: String,
        title: String,
        message: String,
        priority: Int,
        containsSensitiveValues: Bool = true
    ) {
        self.id = id
        self.kind = kind
        self.tone = tone
        self.icon = icon
        self.title = title
        self.message = message
        self.priority = priority
        self.containsSensitiveValues = containsSensitiveValues
    }
}
