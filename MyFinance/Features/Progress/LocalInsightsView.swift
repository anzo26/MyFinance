import SwiftUI

struct LocalInsightsView: View {
    let insights: [LocalInsight]
    let periodTitle: String

    private var attentionInsights: [LocalInsight] {
        insights.filter { $0.tone == .negative || $0.tone == .attention }
    }

    private var positiveInsights: [LocalInsight] {
        insights.filter { $0.tone == .positive }
    }

    private var otherInsights: [LocalInsight] {
        insights.filter {
            $0.tone == .informational || $0.tone == .neutral
        }
    }

    var body: some View {
        List {
            if !attentionInsights.isEmpty {
                insightSection(
                    title: "Pozornost",
                    insights: attentionInsights
                )
            }

            if !positiveInsights.isEmpty {
                insightSection(
                    title: "Dobro ti gre",
                    insights: positiveInsights
                )
            }

            if !otherInsights.isEmpty {
                insightSection(
                    title: "Pregled",
                    insights: otherInsights
                )
            }

            Section {
                Label {
                    Text(
                        "Vpogledi so informativni in temeljijo samo na podatkih, shranjenih v aplikaciji. Transakcij ali stanj ne spreminjajo."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                } icon: {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(.teal)
                }
            }
        }
        .navigationTitle("Vpogledi")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .top, spacing: 0) {
            Text(periodTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.thinMaterial, in: Capsule())
                .padding(.top, 6)
        }
    }

    private func insightSection(
        title: String,
        insights: [LocalInsight]
    ) -> some View {
        Section(title) {
            ForEach(insights) { insight in
                LocalInsightRow(insight: insight)
                    .padding(.vertical, 4)
            }
        }
    }
}
