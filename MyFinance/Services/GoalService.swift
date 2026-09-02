import Foundation

struct GoalProgressSnapshot: Equatable {
    let currentAmount: Decimal
    let remainingAmount: Decimal
    let progressFraction: Double
    let progressPercent: Int
    let isCompleted: Bool
    let isOverdue: Bool
}

struct GoalMilestone: Identifiable, Equatable {
    let percent: Int
    let isReached: Bool

    var id: Int { percent }
}

enum GoalService {
    static let milestonePercents = [25, 50, 75, 100]

    static func currentAmount(
        for goal: FinancialGoal,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) -> Decimal {
        switch goal.trackingMode {
        case .manual:
            return max(goal.manualCurrentAmount, 0)

        case .accountBalance:
            guard let account = goal.linkedAccount else { return 0 }
            return max(
                FinanceCalculator.balance(
                    for: account,
                    transactions: transactions,
                    investmentTransactions: investmentTransactions,
                    upTo: date,
                    calendar: calendar
                ),
                0
            )
        }
    }

    static func snapshot(
        for goal: FinancialGoal,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) -> GoalProgressSnapshot {
        let current = currentAmount(
            for: goal,
            transactions: transactions,
            investmentTransactions: investmentTransactions,
            asOf: date,
            calendar: calendar
        )
        let target = max(goal.targetAmount, 0)
        let completed = target > 0 && current >= target
        let remaining = max(target - current, 0)

        let rawFraction: Double
        if target > 0 {
            rawFraction = (current / target).doubleValue
        } else {
            rawFraction = 0
        }

        let fraction = min(max(rawFraction, 0), 1)
        let percent = Int((fraction * 100).rounded())
        let today = calendar.startOfDay(for: date)
        let overdue = goal.targetDate.map {
            calendar.startOfDay(for: $0) < today && !completed
        } ?? false

        return GoalProgressSnapshot(
            currentAmount: current,
            remainingAmount: remaining,
            progressFraction: fraction,
            progressPercent: percent,
            isCompleted: completed,
            isOverdue: overdue
        )
    }

    static func milestones(
        for goal: FinancialGoal,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) -> [GoalMilestone] {
        let current = currentAmount(
            for: goal,
            transactions: transactions,
            investmentTransactions: investmentTransactions,
            asOf: date,
            calendar: calendar
        )
        let target = max(goal.targetAmount, 0)

        return milestonePercents.map { percent in
            let threshold = target * Decimal(percent) / 100
            return GoalMilestone(
                percent: percent,
                isReached: target > 0 && current >= threshold
            )
        }
    }

    static func requiredMonthlyContribution(
        for goal: FinancialGoal,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) -> Decimal? {
        guard let targetDate = goal.targetDate else { return nil }

        let snapshot = snapshot(
            for: goal,
            transactions: transactions,
            investmentTransactions: investmentTransactions,
            asOf: date,
            calendar: calendar
        )
        guard !snapshot.isCompleted else { return 0 }

        let start = calendar.startOfDay(for: date)
        let end = calendar.startOfDay(for: targetDate)
        guard end >= start else { return nil }

        let components = calendar.dateComponents([.month, .day], from: start, to: end)
        let wholeMonths = max(components.month ?? 0, 0)
        let partialMonth = (components.day ?? 0) > 0 ? 1 : 0
        let months = max(wholeMonths + partialMonth, 1)

        return snapshot.remainingAmount / Decimal(months)
    }

    static func validationIssue(for goal: FinancialGoal) -> String? {
        if goal.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Cilj potrebuje ime."
        }
        if goal.targetAmount <= 0 {
            return "Ciljni znesek mora biti večji od 0."
        }
        if goal.currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Cilj potrebuje veljavno valuto."
        }
        if goal.trackingMode == .accountBalance {
            guard let account = goal.linkedAccount else {
                return "Za samodejno sledenje izberi račun."
            }
            if account.isArchived {
                return "Povezani račun je arhiviran."
            }
        }
        return nil
    }
}
