import SwiftUI

struct GoalsSummaryCard: View {
    let goals: [FinancialGoal]
    let transactions: [FinanceTransaction]
    let investmentTransactions: [InvestmentTransaction]

    init(
        goals: [FinancialGoal],
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = []
    ) {
        self.goals = goals
        self.transactions = transactions
        self.investmentTransactions = investmentTransactions
    }

    private var visibleGoals: [FinancialGoal] {
        goals
            .filter { !$0.isArchived }
            .sorted { lhs, rhs in
                let lhsCompleted = GoalService.snapshot(for: lhs, transactions: transactions, investmentTransactions: investmentTransactions).isCompleted
                let rhsCompleted = GoalService.snapshot(for: rhs, transactions: transactions, investmentTransactions: investmentTransactions).isCompleted

                if lhsCompleted != rhsCompleted {
                    return !lhsCompleted
                }
                if lhs.sortOrder != rhs.sortOrder {
                    return lhs.sortOrder < rhs.sortOrder
                }
                return lhs.createdAt < rhs.createdAt
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                ProgressCardHeader(
                    title: "Finančni cilji",
                    subtitle: "Napredek do pomembnih mejnikov"
                )

                Spacer(minLength: 12)

                NavigationLink {
                    GoalsView()
                } label: {
                    Text(visibleGoals.isEmpty ? "Odpri" : "Vsi")
                        .font(.subheadline.weight(.semibold))
                }
            }

            if visibleGoals.isEmpty {
                NavigationLink {
                    GoalsView()
                } label: {
                    HStack(spacing: 12) {
                        CategoryIconBadge(
                            systemImage: "target",
                            color: .teal,
                            size: 42,
                            cornerRadius: 12
                        )

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Dodaj prvi finančni cilj")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)

                            Text("Rezerva, dopust, avto ali drug cilj.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                ForEach(Array(visibleGoals.prefix(3))) { goal in
                    if goal.id != visibleGoals.first?.id {
                        Divider()
                    }

                    NavigationLink {
                        GoalDetailView(goal: goal)
                    } label: {
                        GoalProgressCard(
                            goal: goal,
                            transactions: transactions,
                            investmentTransactions: investmentTransactions,
                            showsDetails: true
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .progressCardStyle()
    }
}
