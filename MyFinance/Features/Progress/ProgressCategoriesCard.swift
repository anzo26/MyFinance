import Charts
import SwiftUI

struct ProgressCategoriesCard: View {
    let analytics: ProgressAnalytics
    let currencyCode: String
    let onSelectCategory: (CategorySpending, TransactionType) -> Void
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false
    @State private var selectedFlow: CategoryFlow = .expenses

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ProgressCardHeader(
                title: selectedFlow.headerTitle,
                subtitle: analytics.periodTitle
            )

            Picker("Vrsta", selection: $selectedFlow) {
                ForEach(CategoryFlow.allCases) { flow in
                    Text(flow.title).tag(flow)
                }
            }
            .pickerStyle(.segmented)

            if categoryItems.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "chart.pie")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text(selectedFlow.emptyMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 190)
            } else {
                ZStack {
                    Chart(categoryItems) { item in
                        SectorMark(
                            angle: .value(selectedFlow.chartValueLabel, item.amount.doubleValue),
                            innerRadius: .ratio(0.64),
                            angularInset: 2
                        )
                        .foregroundStyle(categoryColor(for: item))
                    }
                    .chartLegend(.hidden)

                    VStack(spacing: 2) {
                        Text(selectedFlow.centerTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(amountsHidden ? "******" : MoneyFormatter.string(categoryTotal, currencyCode: currencyCode))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                }
                .frame(height: 200)

                VStack(spacing: 13) {
                    ForEach(categoryItems) { item in
                        if item.categoryID != nil {
                            Button {
                                onSelectCategory(item, selectedFlow.transactionType)
                            } label: {
                                categoryRow(item, showsDisclosure: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Prikaže transakcije te kategorije v izbranem obdobju")
                        } else {
                            categoryRow(item, showsDisclosure: false)
                        }
                    }
                }
            }
        }
        .progressCardStyle()
    }

    private var categoryItems: [CategorySpending] {
        switch selectedFlow {
        case .expenses:
            return analytics.spending
        case .income:
            return analytics.incomeByCategory
        }
    }

    private var categoryTotal: Decimal {
        switch selectedFlow {
        case .expenses:
            return analytics.totalSpending
        case .income:
            return analytics.totalIncomeByCategory
        }
    }

    private func categoryRow(_ item: CategorySpending, showsDisclosure: Bool) -> some View {
        let color = categoryColor(for: item)
        let share = categoryShare(for: item)

        return VStack(spacing: 7) {
            HStack(spacing: 10) {
                CategoryIconBadge(
                    systemImage: item.icon,
                    color: color,
                    size: 30,
                    cornerRadius: 9,
                    font: .caption.weight(.semibold)
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Text(share.formatted(.percent.precision(.fractionLength(0))))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(amountsHidden ? "******" : MoneyFormatter.string(item.amount, currencyCode: currencyCode))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()

                if showsDisclosure {
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.10))
                    Capsule()
                        .fill(color.opacity(0.75))
                        .frame(width: geometry.size.width * min(max(share, 0), 1))
                }
            }
            .frame(height: 5)
        }
    }

    private func categoryShare(for item: CategorySpending) -> Double {
        guard categoryTotal > 0 else { return 0 }
        return item.amount.doubleValue / categoryTotal.doubleValue
    }

    private func categoryColor(for item: CategorySpending) -> Color {
        guard let colorKey = item.colorKey,
              let categoryColor = CategoryColor(rawValue: colorKey) else {
            return Color.gray
        }
        return categoryColor.color
    }
}

private enum CategoryFlow: String, CaseIterable, Identifiable, Hashable {
    case expenses
    case income

    var id: String { rawValue }

    var title: String {
        switch self {
        case .expenses: return "Odhodki"
        case .income: return "Prihodki"
        }
    }

    var headerTitle: String {
        switch self {
        case .expenses: return "Poraba po kategorijah"
        case .income: return "Prihodki po kategorijah"
        }
    }

    var centerTitle: String { title }

    var chartValueLabel: String {
        switch self {
        case .expenses: return "Poraba"
        case .income: return "Prihodki"
        }
    }

    var emptyMessage: String {
        switch self {
        case .expenses: return "V izbranem obdobju še ni odhodkov."
        case .income: return "V izbranem obdobju še ni prihodkov."
        }
    }

    var transactionType: TransactionType {
        switch self {
        case .expenses: return .expense
        case .income: return .income
        }
    }
}
