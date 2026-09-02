import SwiftUI

struct GoalProgressCard: View {
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    let goal: FinancialGoal
    let transactions: [FinanceTransaction]
    let investmentTransactions: [InvestmentTransaction]
    var showsDetails: Bool

    init(
        goal: FinancialGoal,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        showsDetails: Bool = true
    ) {
        self.goal = goal
        self.transactions = transactions
        self.investmentTransactions = investmentTransactions
        self.showsDetails = showsDetails
    }

    private var snapshot: GoalProgressSnapshot {
        GoalService.snapshot(
            for: goal,
            transactions: transactions,
            investmentTransactions: investmentTransactions
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CategoryIconBadge(
                    systemImage: goal.icon,
                    color: goal.displayColor,
                    size: 42,
                    cornerRadius: 12
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(goal.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(statusColor)
                        .lineLimit(1)
                }

                Spacer(minLength: 12)

                Text("\(snapshot.progressPercent) %")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(goal.displayColor)
            }

            SwiftUI.ProgressView(value: snapshot.progressFraction)
                .tint(goal.displayColor)

            if showsDetails {
                HStack {
                    Text(
                        amountsHidden
                            ? "••••••"
                            : MoneyFormatter.string(
                                snapshot.currentAmount,
                                currencyCode: goal.currencyCode
                            )
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(amountsHidden ? Color.secondary : Color.primary)

                    Spacer()

                    Text(
                        amountsHidden
                            ? "od ••••••"
                            : "od \(MoneyFormatter.string(goal.targetAmount, currencyCode: goal.currencyCode))"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var statusText: String {
        if snapshot.isCompleted {
            return "Cilj dosežen"
        }
        if snapshot.isOverdue {
            return "Rok je potekel"
        }
        if goal.trackingMode == .accountBalance {
            guard let account = goal.linkedAccount else {
                return "Račun ni na voljo"
            }
            if account.isArchived {
                return "Povezani račun je arhiviran"
            }
        }
        if let targetDate = goal.targetDate {
            return "Do \(targetDate.formatted(date: .abbreviated, time: .omitted))"
        }
        return goal.trackingMode.title
    }

    private var statusColor: Color {
        if snapshot.isCompleted { return .green }
        if snapshot.isOverdue { return .orange }
        return .secondary
    }

    private var accessibilityText: String {
        if amountsHidden {
            return "\(goal.name), \(snapshot.progressPercent) odstotkov, zneski skriti"
        }

        return "\(goal.name), \(snapshot.progressPercent) odstotkov, \(MoneyFormatter.string(snapshot.currentAmount, currencyCode: goal.currencyCode)) od \(MoneyFormatter.string(goal.targetAmount, currencyCode: goal.currencyCode))"
    }
}
