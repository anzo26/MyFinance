import Charts
import SwiftUI

struct ProgressCashFlowCard: View {
    let analytics: ProgressAnalytics
    let currencyCode: String
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    private var savingsRateText: String {
        guard let rate = analytics.savingsRate else { return "-" }
        return rate.formatted(.number.precision(.fractionLength(0))) + " %"
    }

    private var savingsRateTint: Color {
        guard let rate = analytics.savingsRate else { return Color.secondary }
        return rate >= 0 ? Color.green : Color.red
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ProgressCardHeader(
                title: "Cashflow",
                subtitle: analytics.periodTitle
            )

            VStack(spacing: 14) {
                HStack(spacing: 0) {
                    cashFlowValue(
                        title: "Prihodki",
                        value: analytics.cashFlow.income,
                        color: Color.green
                    )

                    Divider()
                        .frame(height: 42)
                        .padding(.horizontal, 12)

                    cashFlowValue(
                        title: "Odhodki",
                        value: analytics.cashFlow.expenses,
                        color: Color.red
                    )
                }

                Divider()

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Neto cashflow")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(amountsHidden ? "******" : MoneyFormatter.signedString(analytics.savings, currencyCode: currencyCode))
                            .font(.title3.weight(.bold))
                            .foregroundStyle(amountsHidden ? Color.secondary : (analytics.savings >= 0 ? Color.green : Color.red))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    Spacer(minLength: 16)

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Stopnja prihranka")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(amountsHidden ? "******" : savingsRateText)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(amountsHidden ? Color.secondary : savingsRateTint)
                            .monospacedDigit()
                    }
                }
            }
            .padding(14)
            .background(
                Color.secondary.opacity(0.06),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )

            HStack(spacing: 16) {
                legendItem(title: "Prihodki", color: Color.green)
                legendItem(title: "Odhodki", color: Color.red)
            }

            if analytics.cashFlowHistory.allSatisfy({ $0.income == 0 && $0.expenses == 0 }) {
                VStack(spacing: 10) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("V izbranem obdobju še ni prihodkov ali odhodkov.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 190)
            } else {
                Chart {
                    ForEach(analytics.cashFlowHistory) { item in
                        BarMark(
                            x: .value("Obdobje", item.label),
                            y: .value("Znesek", item.income.doubleValue)
                        )
                        .foregroundStyle(Color.green)
                        .position(by: .value("Vrsta", "Prihodki"))
                        .cornerRadius(4)

                        BarMark(
                            x: .value("Obdobje", item.label),
                            y: .value("Znesek", item.expenses.doubleValue)
                        )
                        .foregroundStyle(Color.red)
                        .position(by: .value("Vrsta", "Odhodki"))
                        .cornerRadius(4)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 7))
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                        AxisTick()
                        if !amountsHidden {
                            AxisValueLabel()
                        }
                    }
                }
                .frame(height: 240)
            }
        }
        .progressCardStyle()
    }

    private func cashFlowValue(title: String, value: Decimal, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: currencyCode))
                .font(.headline.weight(.bold))
                .foregroundStyle(amountsHidden ? Color.secondary : color)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legendItem(title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
