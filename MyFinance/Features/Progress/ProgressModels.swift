import Foundation
import SwiftUI

enum ProgressPeriod: String, CaseIterable, Identifiable {
    case month
    case year
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .month: return "Mesec"
        case .year: return "Leto"
        case .all: return "Vse"
        }
    }

    var icon: String {
        switch self {
        case .month: return "calendar"
        case .year: return "calendar.badge.clock"
        case .all: return "clock.arrow.circlepath"
        }
    }
}

enum ProgressSection: String, CaseIterable, Identifiable {
    case overview
    case cashFlow
    case categories

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Pregled"
        case .cashFlow: return "Cashflow"
        case .categories: return "Kategorije"
        }
    }
}

struct ProgressNetWorthPoint: Identifiable {
    let label: String
    let value: Decimal
    let isComplete: Bool

    init(label: String, value: Decimal, isComplete: Bool = true) {
        self.label = label
        self.value = value
        self.isComplete = isComplete
    }

    var id: String { label }
}

struct ProgressCashFlowPoint: Identifiable {
    let label: String
    let income: Decimal
    let expenses: Decimal

    var id: String { label }
}

struct ProgressCashFlowSummary {
    let income: Decimal
    let expenses: Decimal
}

struct ProgressComparisonSnapshot {
    let range: DateInterval
    let cashFlow: ProgressCashFlowSummary
    let savingsRate: Double?
    let spending: [CategorySpending]
}

extension View {
    func progressCardStyle() -> some View {
        self
            .padding(16)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct ProgressCardHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
