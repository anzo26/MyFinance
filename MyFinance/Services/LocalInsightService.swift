import Foundation

private struct CategoryInsightCandidate {
    let insight: LocalInsight
    let categoryID: String
}

private struct CategoryChange {
    let id: String
    let name: String
    let icon: String
    let currentAmount: Decimal
    let previousAmount: Decimal

    var difference: Decimal {
        currentAmount - previousAmount
    }
}

enum LocalInsightService {
    private static let maximumInsightCount = 6

    static func makeInsights(
        analytics: ProgressAnalytics,
        goals: [FinancialGoal],
        investmentTransactions: [InvestmentTransaction] = []
    ) -> [LocalInsight] {
        let hasCurrentActivity = analytics.cashFlow.income > 0 || analytics.cashFlow.expenses > 0

        guard hasCurrentActivity else {
            var insights = [makeNoDataInsight(periodTitle: analytics.periodTitle)]

            if analytics.isCurrentPeriod,
                let goalInsight = makeGoalInsight(
                    goals: goals,
                    transactions: analytics.transactions,
                    investmentTransactions: investmentTransactions,
                    asOf: analytics.periodRange.end,
                    calendar: analytics.calendar
                )
            {
                insights.append(goalInsight)
            }

            return finalized(insights)
        }

        var insights: [LocalInsight] = []

        if let cashFlowInsight = makeCashFlowInsight(analytics: analytics) {
            insights.append(cashFlowInsight)
        }

        if let spendingInsight = makeSpendingTrendInsight(analytics: analytics) {
            insights.append(spendingInsight)
        }

        let categoryTrend = makeCategoryTrendInsight(analytics: analytics)
        if let categoryTrend {
            insights.append(categoryTrend.insight)
        }

        if let topCategoryInsight = makeTopCategoryInsight(
            analytics: analytics,
            excludingCategoryID: categoryTrend?.categoryID
        ) {
            insights.append(topCategoryInsight)
        }

        if let averageInsight = makeAverageSpendingInsight(analytics: analytics) {
            insights.append(averageInsight)
        }

        if analytics.isCurrentPeriod,
            let goalInsight = makeGoalInsight(
                goals: goals,
                transactions: analytics.transactions,
                investmentTransactions: investmentTransactions,
                asOf: analytics.periodRange.end,
                calendar: analytics.calendar
            )
        {
            insights.append(goalInsight)
        }

        if insights.isEmpty {
            insights.append(makeNoDataInsight(periodTitle: analytics.periodTitle))
        }

        return finalized(insights)
    }

    private static func makeCashFlowInsight(
        analytics: ProgressAnalytics
    ) -> LocalInsight? {
        let income = analytics.cashFlow.income
        let expenses = analytics.cashFlow.expenses
        let savings = analytics.savings

        if income == 0, expenses > 0 {
            return LocalInsight(
                id: "cash-flow-no-income",
                kind: .cashFlow,
                tone: .negative,
                icon: "exclamationmark.triangle.fill",
                title: "Odhodki brez zabeleženih prihodkov",
                message:
                    "V izbranem obdobju imaš \(money(expenses, currencyCode: analytics.baseCurrency)) odhodkov, prihodkov pa še ni.",
                priority: 10
            )
        }

        if savings < 0 {
            return LocalInsight(
                id: "cash-flow-negative",
                kind: .cashFlow,
                tone: .negative,
                icon: "arrow.down.right.circle.fill",
                title: "Odhodki presegajo prihodke",
                message:
                    "Razlika v izbranem obdobju je \(money(savings.magnitude, currencyCode: analytics.baseCurrency)) v minusu.",
                priority: 10
            )
        }

        guard let currentRate = analytics.savingsRate else { return nil }

        if let previousRate = analytics.previousComparison?.savingsRate {
            let pointChange = currentRate - previousRate

            if pointChange >= 5 {
                return LocalInsight(
                    id: "savings-rate-improved",
                    kind: .savingsRate,
                    tone: .positive,
                    icon: "chart.line.uptrend.xyaxis",
                    title: "Stopnja prihranka se izboljšuje",
                    message:
                        "Znaša \(percent(currentRate)) in je za \(percentagePoints(pointChange)) višja kot v prejšnjem primerljivem obdobju.",
                    priority: 35
                )
            }

            if pointChange <= -5 {
                return LocalInsight(
                    id: "savings-rate-declined",
                    kind: .savingsRate,
                    tone: .attention,
                    icon: "chart.line.downtrend.xyaxis",
                    title: "Stopnja prihranka je nižja",
                    message:
                        "Znaša \(percent(currentRate)) in je za \(percentagePoints(pointChange.magnitude)) nižja kot v prejšnjem primerljivem obdobju.",
                    priority: 22
                )
            }
        }

        if currentRate >= 20 {
            return LocalInsight(
                id: "savings-rate-strong",
                kind: .savingsRate,
                tone: .positive,
                icon: "leaf.fill",
                title: "Močna stopnja prihranka",
                message:
                    "V izbranem obdobju si prihranil \(money(savings, currencyCode: analytics.baseCurrency)), kar predstavlja \(percent(currentRate)) prihodkov.",
                priority: 45
            )
        }

        return LocalInsight(
            id: "cash-flow-positive",
            kind: .cashFlow,
            tone: .informational,
            icon: "equal.circle.fill",
            title: "Pozitiven cashflow",
            message:
                "Po odhodkih ti je v izbranem obdobju ostalo \(money(savings, currencyCode: analytics.baseCurrency)); stopnja prihranka je \(percent(currentRate)).",
            priority: 55
        )
    }

    private static func makeSpendingTrendInsight(
        analytics: ProgressAnalytics
    ) -> LocalInsight? {
        guard let previous = analytics.previousComparison else { return nil }

        let currentExpenses = analytics.cashFlow.expenses
        let previousExpenses = previous.cashFlow.expenses

        guard currentExpenses > 0 || previousExpenses > 0 else { return nil }

        if previousExpenses == 0 {
            return LocalInsight(
                id: "spending-first-comparison",
                kind: .spendingTrend,
                tone: .informational,
                icon: "chart.bar.fill",
                title: "Prvi podatki za primerjavo",
                message:
                    "V izbranem obdobju si porabil \(money(currentExpenses, currencyCode: analytics.baseCurrency)). Naslednje primerljivo obdobje bo pokazalo jasnejši trend.",
                priority: 65
            )
        }

        let difference = currentExpenses - previousExpenses
        let changePercent = difference.doubleValue / previousExpenses.doubleValue * 100

        if abs(changePercent) < 5 {
            return LocalInsight(
                id: "spending-stable",
                kind: .spendingTrend,
                tone: .neutral,
                icon: "equal.circle.fill",
                title: "Poraba je stabilna",
                message: "Poraba se je glede na prejšnje primerljivo obdobje spremenila za manj kot 5 %.",
                priority: 80,
                containsSensitiveValues: false
            )
        }

        if difference > 0 {
            return LocalInsight(
                id: "spending-increased",
                kind: .spendingTrend,
                tone: .attention,
                icon: "arrow.up.right",
                title: "Poraba je višja",
                message:
                    "Porabil si \(money(difference, currencyCode: analytics.baseCurrency)) oziroma \(percent(changePercent.magnitude)) več kot v prejšnjem primerljivem obdobju.",
                priority: 20
            )
        }

        return LocalInsight(
            id: "spending-decreased",
            kind: .spendingTrend,
            tone: .positive,
            icon: "arrow.down.right",
            title: "Poraba je nižja",
            message:
                "Porabil si \(money(difference.magnitude, currencyCode: analytics.baseCurrency)) oziroma \(percent(changePercent.magnitude)) manj kot v prejšnjem primerljivem obdobju.",
            priority: 40
        )
    }

    private static func makeCategoryTrendInsight(
        analytics: ProgressAnalytics
    ) -> CategoryInsightCandidate? {
        guard let previous = analytics.previousComparison else { return nil }

        let currentByID = Dictionary(uniqueKeysWithValues: analytics.spending.map { ($0.id, $0) })
        let previousByID = Dictionary(uniqueKeysWithValues: previous.spending.map { ($0.id, $0) })
        let allIDs = Set(currentByID.keys).union(previousByID.keys)

        let changes = allIDs.compactMap { id -> CategoryChange? in
            guard let current = currentByID[id] ?? previousByID[id] else { return nil }

            return CategoryChange(
                id: id,
                name: current.name,
                icon: current.icon,
                currentAmount: currentByID[id]?.amount ?? 0,
                previousAmount: previousByID[id]?.amount ?? 0
            )
        }

        let comparisonTotal = max(
            analytics.totalSpending,
            previous.spending.reduce(Decimal.zero) { $0 + $1.amount }
        )

        if let increase =
            changes
            .filter({ $0.difference > 0 && isMeaningful($0, comparisonTotal: comparisonTotal) })
            .max(by: { $0.difference < $1.difference })
        {
            let detail: String

            if increase.previousAmount > 0 {
                let change = increase.difference.doubleValue / increase.previousAmount.doubleValue * 100
                detail =
                    "Poraba v kategoriji \(increase.name) je za \(money(increase.difference, currencyCode: analytics.baseCurrency)) oziroma \(percent(change.magnitude)) višja kot prej."
            } else {
                detail =
                    "V kategoriji \(increase.name) se je pojavila nova poraba v višini \(money(increase.currentAmount, currencyCode: analytics.baseCurrency))."
            }

            return CategoryInsightCandidate(
                insight: LocalInsight(
                    id: "category-increase-\(increase.id)",
                    kind: .categoryTrend,
                    tone: .attention,
                    icon: increase.icon,
                    title: "Največji porast: \(increase.name)",
                    message: detail,
                    priority: 30
                ),
                categoryID: increase.id
            )
        }

        if let decrease =
            changes
            .filter({ $0.difference < 0 && isMeaningful($0, comparisonTotal: comparisonTotal) })
            .min(by: { $0.difference < $1.difference })
        {
            let detail: String

            if decrease.previousAmount > 0 {
                let change = decrease.difference.magnitude.doubleValue / decrease.previousAmount.doubleValue * 100
                detail =
                    "Porabo v kategoriji \(decrease.name) si zmanjšal za \(money(decrease.difference.magnitude, currencyCode: analytics.baseCurrency)) oziroma \(percent(change))."
            } else {
                detail = "Poraba v kategoriji \(decrease.name) je v izbranem obdobju nižja."
            }

            return CategoryInsightCandidate(
                insight: LocalInsight(
                    id: "category-decrease-\(decrease.id)",
                    kind: .categoryTrend,
                    tone: .positive,
                    icon: decrease.icon,
                    title: "Največji prihranek: \(decrease.name)",
                    message: detail,
                    priority: 48
                ),
                categoryID: decrease.id
            )
        }

        return nil
    }

    private static func makeTopCategoryInsight(
        analytics: ProgressAnalytics,
        excludingCategoryID: String?
    ) -> LocalInsight? {
        guard analytics.totalSpending > 0 else { return nil }

        guard let topCategory = analytics.spending.first,
            topCategory.id != excludingCategoryID
        else {
            return nil
        }

        let share = topCategory.amount.doubleValue / analytics.totalSpending.doubleValue * 100

        return LocalInsight(
            id: "top-category-\(topCategory.id)",
            kind: .topCategory,
            tone: .informational,
            icon: topCategory.icon,
            title: "Največji del porabe: \(topCategory.name)",
            message:
                "Kategorija predstavlja \(percent(share)) vseh odhodkov oziroma \(money(topCategory.amount, currencyCode: analytics.baseCurrency)).",
            priority: 70
        )
    }

    private static func makeAverageSpendingInsight(
        analytics: ProgressAnalytics
    ) -> LocalInsight? {
        guard analytics.period != .month, analytics.cashFlow.expenses > 0 else { return nil }

        let startMonth = analytics.calendar.startOfMonth(for: analytics.periodRange.start)
        let endMonth = analytics.calendar.startOfMonth(for: analytics.periodRange.end)
        let monthDifference =
            analytics.calendar.dateComponents(
                [.month],
                from: startMonth,
                to: endMonth
            ).month ?? 0
        let monthCount = max(monthDifference + 1, 1)
        let average = analytics.cashFlow.expenses / Decimal(monthCount)

        return LocalInsight(
            id: "average-monthly-spending",
            kind: .averageSpending,
            tone: .neutral,
            icon: "calendar.badge.clock",
            title: "Povprečna mesečna poraba",
            message:
                "V analiziranem obdobju znaša približno \(money(average, currencyCode: analytics.baseCurrency)) na mesec.",
            priority: 75
        )
    }

    private static func makeGoalInsight(
        goals: [FinancialGoal],
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction],
        asOf date: Date,
        calendar: Calendar
    ) -> LocalInsight? {
        let visibleGoals = goals.filter { !$0.isArchived }
        guard !visibleGoals.isEmpty else { return nil }

        let snapshots = visibleGoals.map { goal in
            (
                goal: goal,
                snapshot: GoalService.snapshot(
                    for: goal,
                    transactions: transactions,
                    investmentTransactions: investmentTransactions,
                    asOf: date,
                    calendar: calendar
                )
            )
        }

        if let overdue =
            snapshots
            .filter({ $0.snapshot.isOverdue })
            .sorted(by: {
                ($0.goal.targetDate ?? .distantFuture) < ($1.goal.targetDate ?? .distantFuture)
            })
            .first
        {
            return LocalInsight(
                id: "goal-overdue-\(overdue.goal.id.uuidString)",
                kind: .goal,
                tone: .attention,
                icon: "calendar.badge.exclamationmark",
                title: "Cilj je po roku: \(overdue.goal.name)",
                message:
                    "Do ciljnega zneska ti manjka še \(money(overdue.snapshot.remainingAmount, currencyCode: overdue.goal.currencyCode)).",
                priority: 12
            )
        }

        if let completed =
            snapshots
            .filter({ $0.snapshot.isCompleted })
            .sorted(by: { $0.goal.updatedAt > $1.goal.updatedAt })
            .first
        {
            return LocalInsight(
                id: "goal-completed-\(completed.goal.id.uuidString)",
                kind: .goal,
                tone: .positive,
                icon: "trophy.fill",
                title: "Cilj dosežen: \(completed.goal.name)",
                message:
                    "Dosegel si ciljni znesek \(money(completed.goal.targetAmount, currencyCode: completed.goal.currencyCode)).",
                priority: 32
            )
        }

        guard
            let closest =
                snapshots
                .filter({ !$0.snapshot.isCompleted })
                .max(by: { $0.snapshot.progressFraction < $1.snapshot.progressFraction })
        else {
            return nil
        }

        if closest.snapshot.progressFraction >= 0.75 {
            return LocalInsight(
                id: "goal-near-\(closest.goal.id.uuidString)",
                kind: .goal,
                tone: .positive,
                icon: closest.goal.icon,
                title: "Cilj je blizu: \(closest.goal.name)",
                message:
                    "Napredek je \(closest.snapshot.progressPercent) %; manjka še \(money(closest.snapshot.remainingAmount, currencyCode: closest.goal.currencyCode)).",
                priority: 42
            )
        }

        if let monthly = GoalService.requiredMonthlyContribution(
            for: closest.goal,
            transactions: transactions,
            investmentTransactions: investmentTransactions,
            asOf: date,
            calendar: calendar
        ), monthly > 0, let targetDate = closest.goal.targetDate {
            return LocalInsight(
                id: "goal-pace-\(closest.goal.id.uuidString)",
                kind: .goal,
                tone: .informational,
                icon: closest.goal.icon,
                title: "Tempo za cilj: \(closest.goal.name)",
                message:
                    "Za dosego do \(formattedDate(targetDate)) potrebuješ približno \(money(monthly, currencyCode: closest.goal.currencyCode)) na mesec.",
                priority: 68
            )
        }

        return nil
    }

    private static func makeNoDataInsight(periodTitle: String) -> LocalInsight {
        LocalInsight(
            id: "no-data-\(periodTitle)",
            kind: .dataAvailability,
            tone: .neutral,
            icon: "chart.xyaxis.line",
            title: "Ni podatkov za izbrano obdobje",
            message: "Dodaj prihodke ali odhodke, da se prikažejo primerjave in uporabni lokalni vpogledi.",
            priority: 5,
            containsSensitiveValues: false
        )
    }

    private static func isMeaningful(
        _ change: CategoryChange,
        comparisonTotal: Decimal
    ) -> Bool {
        guard change.difference != 0 else { return false }

        if change.previousAmount > 0 {
            let percentage =
                change.difference.magnitude.doubleValue
                / change.previousAmount.doubleValue * 100
            if percentage >= 10 {
                return true
            }
        }

        guard comparisonTotal > 0 else { return true }
        let share = change.difference.magnitude.doubleValue / comparisonTotal.doubleValue
        return share >= 0.05
    }

    private static func finalized(_ insights: [LocalInsight]) -> [LocalInsight] {
        var seenIDs = Set<String>()

        return Array(
            insights
                .sorted {
                    if $0.priority != $1.priority {
                        return $0.priority < $1.priority
                    }
                    return $0.id < $1.id
                }
                .filter { seenIDs.insert($0.id).inserted }
                .prefix(maximumInsightCount)
        )
    }

    private static func money(_ amount: Decimal, currencyCode: String) -> String {
        MoneyFormatter.string(amount, currencyCode: currencyCode)
    }

    private static func percent(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0))) + " %"
    }

    private static func percentagePoints(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0))) + " odstotnih točk"
    }

    private static func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
