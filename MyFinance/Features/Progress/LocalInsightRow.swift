import SwiftUI

struct LocalInsightRow: View {
    let insight: LocalInsight
    var compact = false

    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    private var displayedMessage: String {
        if amountsHidden && insight.containsSensitiveValues {
            return "Podrobnosti so skrite. Zneske lahko prikažeš z ikono očesa na Pregledu."
        }
        return insight.message
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            CategoryIconBadge(
                systemImage: insight.icon,
                color: insight.displayColor,
                size: compact ? 36 : 42,
                cornerRadius: compact ? 10 : 12,
                font: compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold)
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(compact ? .subheadline.weight(.semibold) : .body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(displayedMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(compact ? 2 : nil)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
