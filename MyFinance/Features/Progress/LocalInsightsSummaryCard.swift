import SwiftUI

struct LocalInsightsSummaryCard: View {
    let insights: [LocalInsight]
    let periodTitle: String

    private var previewInsights: ArraySlice<LocalInsight> {
        insights.prefix(3)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                ProgressCardHeader(
                    title: "Lokalni vpogledi",
                    subtitle: periodTitle
                )

                Spacer(minLength: 12)

                NavigationLink {
                    LocalInsightsView(
                        insights: insights,
                        periodTitle: periodTitle
                    )
                } label: {
                    Text("Vsi")
                        .font(.subheadline.weight(.semibold))
                }
            }

            ForEach(Array(previewInsights.enumerated()), id: \.element.id) { index, insight in
                if index > 0 {
                    Divider()
                }

                LocalInsightRow(insight: insight, compact: true)
            }

            HStack(spacing: 6) {
                Image(systemName: "lock.shield")
                Text("Izračunano lokalno iz tvojih podatkov.")
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .progressCardStyle()
    }
}
