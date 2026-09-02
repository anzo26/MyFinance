import Charts
import SwiftUI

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
                Text(
                    amountsHidden
                        ? "******"
                        : MoneyFormatter.string(
                            analytics.netWorth,
                            currencyCode: currencyCode
                        )
                )
                .font(.title2.weight(.bold))
                .monospacedDigit()

                Text(
                    amountsHidden
                        ? "******"
                        : MoneyFormatter.signedString(
                            analytics.netWorthChange,
                            currencyCode: currencyCode
                        )
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(
                    amountsHidden
                        ? Color.secondary
                        : (analytics.netWorthChange >= 0 ? Color.green : Color.red)
                )
            }


            if !analytics.netWorthIsComplete || analytics.netWorthHistory.contains(where: { !$0.isComplete }) {
                Label(
                    "Del zgodovine investicij nima znane cene, zato so nekatere točke lahko nepopolne.",
                    systemImage: "exclamationmark.triangle"
                )
                .font(.caption)
                .foregroundStyle(.orange)
            }

            if analytics.netWorthHistory.count <= 1 {
                Text("Za graf potrebuješ več podatkov znotraj izbranega obdobja.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 150, alignment: .center)
            } else if amountsHidden {
                VStack(spacing: 8) {
                    Image(systemName: "eye.slash")
                        .font(.title3)
                    Text("Graf neto premoženja je skrit")
                        .font(.subheadline.weight(.semibold))
                    Text("Prikaži zneske, da se prikaže tudi oblika gibanja premoženja.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 150)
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
                    .lineStyle(
                        StrokeStyle(
                            lineWidth: 2.5,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 6))
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel()
                    }
                }
                .frame(height: 210)
            }
        }
        .progressCardStyle()
    }
}
