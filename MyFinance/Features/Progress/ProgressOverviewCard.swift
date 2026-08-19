import Charts
import SwiftUI

struct ProgressInsightCard: View {
    let insight: ProgressInsight
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: insight.icon)
                .font(.headline)
                .foregroundStyle(insight.tint)
                .frame(width: 38, height: 38)
                .background(
                    insight.tint.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 5) {
                Text(insight.title)
                    .font(.headline)

                Text(amountsHidden
                    ? "Zneski so skriti. Prikažes jih lahko z ikono očesa na Pregledu."
                    : insight.message
                )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(insight.tint.opacity(0.16), lineWidth: 1)
        }
    }
}

struct ProgressNetWorthCard: View {
    let analytics: ProgressAnalytics
    let currencyCode: String
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ProgressCardHeader(
                title: "Neto premoženje",
                subtitle: analytics.netWorthSubtitle
            )

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(amountsHidden ? "******" : MoneyFormatter.string(analytics.netWorth, currencyCode: currencyCode))
                    .font(.title2.weight(.bold))
                    .monospacedDigit()

                Text(amountsHidden ? "******" : MoneyFormatter.signedString(analytics.netWorthChange, currencyCode: currencyCode))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(amountsHidden ? Color.secondary : (analytics.netWorthChange >= 0 ? Color.green : Color.red))
            }

            if analytics.netWorthHistory.count <= 1 {
                Text("Za graf potrebuješ več podatkov znotraj izbranega obdobja.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 150, alignment: .center)
            } else {
                Chart(analytics.netWorthHistory) { point in
                    AreaMark(
                        x: .value("Obdobje", point.label),
                        y: .value("Premoženje", point.value.doubleValue)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.teal.opacity(0.24), Color.teal.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Obdobje", point.label),
                        y: .value("Premoženje", point.value.doubleValue)
                    )
                    .foregroundStyle(Color.teal)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 6))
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
                .frame(height: 210)
            }
        }
        .progressCardStyle()
    }
}
