import Foundation

final class ProgressAnalytics {
    let accounts: [Account]
    let transactions: [FinanceTransaction]
    let investmentTransactions: [InvestmentTransaction]
    let holdings: [Holding]
    let priceSnapshots: [HoldingPriceSnapshot]
    let balanceSnapshots: [BalanceSnapshot]
    let assets: [Asset]
    let liabilities: [Liability]
    let assetValueSnapshots: [AssetValueSnapshot]
    let liabilityBalanceSnapshots: [LiabilityBalanceSnapshot]
    let period: ProgressPeriod
    let selectedDate: Date
    let baseCurrency: String
    let now: Date
    let calendar: Calendar

    init(
        accounts: [Account],
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        holdings: [Holding] = [],
        priceSnapshots: [HoldingPriceSnapshot] = [],
        balanceSnapshots: [BalanceSnapshot] = [],
        assets: [Asset] = [],
        liabilities: [Liability] = [],
        assetValueSnapshots: [AssetValueSnapshot] = [],
        liabilityBalanceSnapshots: [LiabilityBalanceSnapshot] = [],
        period: ProgressPeriod,
        selectedDate: Date,
        baseCurrency: String,
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        self.accounts = accounts
        self.transactions = transactions
        self.investmentTransactions = investmentTransactions
        self.holdings = holdings
        self.priceSnapshots = priceSnapshots
        self.balanceSnapshots = balanceSnapshots
        self.assets = assets
        self.liabilities = liabilities
        self.assetValueSnapshots = assetValueSnapshots
        self.liabilityBalanceSnapshots = liabilityBalanceSnapshots
        self.period = period
        self.selectedDate = selectedDate
        self.baseCurrency = baseCurrency
        self.now = now
        self.calendar = calendar
    }

    lazy var periodRange: DateInterval = makePeriodRange()

    lazy var cashFlow: ProgressCashFlowSummary = {
        let values = FinanceCalculator.incomeAndExpenses(
            transactions: transactions,
            from: periodRange.start,
            to: periodRange.end
        )
        return ProgressCashFlowSummary(income: values.income, expenses: values.expenses)
    }()

    lazy var savings: Decimal = cashFlow.income - cashFlow.expenses

    lazy var savingsRate: Double? = FinanceCalculator.savingsRate(
        income: cashFlow.income,
        expenses: cashFlow.expenses
    )

    lazy var spending: [CategorySpending] = FinanceCalculator.categorySpending(
        transactions: transactions,
        from: periodRange.start,
        to: periodRange.end
    )

    lazy var incomeByCategory: [CategorySpending] = FinanceCalculator.categoryIncome(
        transactions: transactions,
        from: periodRange.start,
        to: periodRange.end
    )

    lazy var totalSpending: Decimal = spending.reduce(Decimal.zero) { $0 + $1.amount }
    lazy var totalIncomeByCategory: Decimal = incomeByCategory.reduce(Decimal.zero) { $0 + $1.amount }

    lazy var netWorthSnapshot: HistoricalWealthSnapshot = WealthHistory.snapshot(
        accounts: accounts,
        financeTransactions: transactions,
        assets: assets,
        liabilities: liabilities,
        holdings: holdings,
        investmentTransactions: investmentTransactions,
        priceSnapshots: priceSnapshots,
        balanceSnapshots: balanceSnapshots,
        assetValueSnapshots: assetValueSnapshots,
        liabilityBalanceSnapshots: liabilityBalanceSnapshots,
        asOf: periodRange.end,
        calendar: calendar
    )

    lazy var netWorth: Decimal = netWorthSnapshot.netWorth
    lazy var netWorthIsComplete: Bool = netWorthSnapshot.isComplete

    lazy var netWorthChange: Decimal = {
        let startNetWorth = WealthHistory.netWorth(
            accounts: accounts,
            financeTransactions: transactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            balanceSnapshots: balanceSnapshots,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            asOf: periodRange.start.addingTimeInterval(-1),
            calendar: calendar
        )
        return netWorth - startNetWorth
    }()

    lazy var previousComparison: ProgressComparisonSnapshot? = makePreviousComparison()
    lazy var periodTitle: String = makePeriodTitle()
    lazy var netWorthSubtitle: String = makeNetWorthSubtitle()
    lazy var canMoveForward: Bool = makeCanMoveForward()
    lazy var netWorthHistory: [ProgressNetWorthPoint] = makeNetWorthHistory(range: periodRange)
    lazy var cashFlowHistory: [ProgressCashFlowPoint] = makeCashFlowHistory(range: periodRange)

    var isCurrentPeriod: Bool {
        switch period {
        case .month:
            return calendar.isDate(selectedDate, equalTo: now, toGranularity: .month)
        case .year:
            return calendar.isDate(selectedDate, equalTo: now, toGranularity: .year)
        case .all:
            return true
        }
    }

    private func makePeriodRange() -> DateInterval {
        switch period {
        case .month:
            let start = calendar.startOfMonth(for: selectedDate)
            let naturalEnd = calendar.endOfMonth(for: selectedDate)
            return DateInterval(start: start, end: min(naturalEnd, now))

        case .year:
            let start = startOfYear(for: selectedDate)
            let naturalEnd = endOfYear(for: selectedDate)
            return DateInterval(start: start, end: min(naturalEnd, now))

        case .all:
            return DateInterval(start: min(earliestDataDate, now), end: now)
        }
    }

    private func makePreviousComparison() -> ProgressComparisonSnapshot? {
        guard let range = makePreviousPeriodRange() else { return nil }

        let values = FinanceCalculator.incomeAndExpenses(
            transactions: transactions,
            from: range.start,
            to: range.end
        )
        let cashFlow = ProgressCashFlowSummary(
            income: values.income,
            expenses: values.expenses
        )

        return ProgressComparisonSnapshot(
            range: range,
            cashFlow: cashFlow,
            savingsRate: FinanceCalculator.savingsRate(
                income: cashFlow.income,
                expenses: cashFlow.expenses
            ),
            spending: FinanceCalculator.categorySpending(
                transactions: transactions,
                from: range.start,
                to: range.end
            )
        )
    }

    private func makePreviousPeriodRange() -> DateInterval? {
        switch period {
        case .month:
            guard
                let previousStart = calendar.date(
                    byAdding: .month,
                    value: -1,
                    to: periodRange.start
                )
            else {
                return nil
            }

            let previousEnd: Date
            if isCurrentPeriod {
                previousEnd = min(
                    calendar.date(byAdding: .month, value: -1, to: periodRange.end)
                        ?? calendar.endOfMonth(for: previousStart),
                    calendar.endOfMonth(for: previousStart)
                )
            } else {
                previousEnd = calendar.endOfMonth(for: previousStart)
            }

            return DateInterval(start: previousStart, end: previousEnd)

        case .year:
            guard
                let previousStart = calendar.date(
                    byAdding: .year,
                    value: -1,
                    to: periodRange.start
                )
            else {
                return nil
            }

            let previousEnd: Date
            if isCurrentPeriod {
                previousEnd = min(
                    calendar.date(byAdding: .year, value: -1, to: periodRange.end)
                        ?? endOfYear(for: previousStart),
                    endOfYear(for: previousStart)
                )
            } else {
                previousEnd = endOfYear(for: previousStart)
            }

            return DateInterval(start: previousStart, end: previousEnd)

        case .all:
            return nil
        }
    }

    private func makePeriodTitle() -> String {
        switch period {
        case .month:
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "sl_SI")
            formatter.dateFormat = "LLLL yyyy"
            return formatter.string(from: selectedDate).capitalized

        case .year:
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "sl_SI")
            formatter.dateFormat = "yyyy"
            return formatter.string(from: selectedDate)

        case .all:
            return "Celotno obdobje"
        }
    }

    private func makeNetWorthSubtitle() -> String {
        switch period {
        case .month: return "Računi + investicije + premoženje − obveznosti"
        case .year: return "Celotni neto položaj skozi izbrano leto"
        case .all: return "Dolgoročni razvoj celotnega neto premoženja"
        }
    }

    private func makeCanMoveForward() -> Bool {
        switch period {
        case .month:
            return calendar.startOfMonth(for: selectedDate) < calendar.startOfMonth(for: now)
        case .year:
            return startOfYear(for: selectedDate) < startOfYear(for: now)
        case .all:
            return false
        }
    }

    private var earliestDataDate: Date {
        WealthHistory.earliestRelevantDate(
            accounts: accounts,
            financeTransactions: transactions,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            balanceSnapshots: balanceSnapshots,
            assets: assets,
            liabilities: liabilities,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            fallback: now
        )
    }

    private func makeNetWorthHistory(range: DateInterval) -> [ProgressNetWorthPoint] {
        switch period {
        case .month: return monthlyNetWorthPoints(range: range)
        case .year: return yearlyNetWorthPoints(range: range)
        case .all: return allTimeNetWorthPoints(range: range)
        }
    }

    private func makeCashFlowHistory(range: DateInterval) -> [ProgressCashFlowPoint] {
        switch period {
        case .month: return weeklyCashFlowPoints(range: range)
        case .year: return monthlyCashFlowPoints(range: range)
        case .all: return allTimeCashFlowPoints(range: range)
        }
    }

    private func monthlyNetWorthPoints(range: DateInterval) -> [ProgressNetWorthPoint] {
        var result: [ProgressNetWorthPoint] = []
        var pointDate = range.start

        while pointDate <= range.end {
            let naturalEnd =
                calendar.date(
                    byAdding: DateComponents(day: 1, second: -1),
                    to: calendar.startOfDay(for: pointDate)
                ) ?? pointDate
            let valueDate = min(naturalEnd, range.end)
            result.append(netWorthPoint(date: valueDate, label: dayLabel(valueDate)))

            guard let next = calendar.date(byAdding: .day, value: 5, to: pointDate) else { break }
            pointDate = next
        }

        appendFinalNetWorthPointIfNeeded(
            to: &result,
            date: range.end,
            label: dayLabel(range.end)
        )
        return result
    }

    private func yearlyNetWorthPoints(range: DateInterval) -> [ProgressNetWorthPoint] {
        var result: [ProgressNetWorthPoint] = []
        var month = calendar.startOfMonth(for: range.start)

        while month <= range.end {
            let valueDate = min(calendar.endOfMonth(for: month), range.end)
            result.append(
                netWorthPoint(
                    date: valueDate,
                    label: monthLabel(valueDate, includeYear: false)
                )
            )
            guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
            month = next
        }
        return result
    }

    private func allTimeNetWorthPoints(range: DateInterval) -> [ProgressNetWorthPoint] {
        let startMonth = calendar.startOfMonth(for: range.start)
        let endMonth = calendar.startOfMonth(for: range.end)
        let months = (calendar.dateComponents([.month], from: startMonth, to: endMonth).month ?? 0) + 1

        if months <= 18 {
            var result: [ProgressNetWorthPoint] = []
            var month = startMonth

            while month <= range.end {
                let valueDate = min(calendar.endOfMonth(for: month), range.end)
                result.append(
                    netWorthPoint(
                        date: valueDate,
                        label: monthLabel(valueDate, includeYear: true)
                    )
                )
                guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
                month = next
            }
            return result
        }

        var result: [ProgressNetWorthPoint] = []
        var year = startOfYear(for: range.start)

        while year <= range.end {
            let valueDate = min(endOfYear(for: year), range.end)
            result.append(netWorthPoint(date: valueDate, label: yearLabel(valueDate)))
            guard let next = calendar.date(byAdding: .year, value: 1, to: year) else { break }
            year = next
        }
        return result
    }

    private func netWorthPoint(date: Date, label: String) -> ProgressNetWorthPoint {
        let snapshot = WealthHistory.snapshot(
            accounts: accounts,
            financeTransactions: transactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            balanceSnapshots: balanceSnapshots,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            asOf: date,
            calendar: calendar
        )
        return ProgressNetWorthPoint(
            label: label,
            value: snapshot.netWorth,
            isComplete: snapshot.isComplete
        )
    }

    private func appendFinalNetWorthPointIfNeeded(
        to result: inout [ProgressNetWorthPoint],
        date: Date,
        label: String
    ) {
        guard result.last?.label != label else { return }
        result.append(netWorthPoint(date: date, label: label))
    }

    private func weeklyCashFlowPoints(range: DateInterval) -> [ProgressCashFlowPoint] {
        var result: [ProgressCashFlowPoint] = []
        var start = range.start

        while start <= range.end {
            let nextStart = calendar.date(byAdding: .day, value: 7, to: start) ?? range.end
            let end = min(nextStart.addingTimeInterval(-1), range.end)
            let values = FinanceCalculator.incomeAndExpenses(
                transactions: transactions,
                from: start,
                to: end
            )
            result.append(
                ProgressCashFlowPoint(
                    label: weekLabel(from: start, to: end),
                    income: values.income,
                    expenses: values.expenses
                )
            )

            guard nextStart > start, nextStart <= range.end else { break }
            start = nextStart
        }
        return result
    }

    private func monthlyCashFlowPoints(range: DateInterval) -> [ProgressCashFlowPoint] {
        var result: [ProgressCashFlowPoint] = []
        var month = calendar.startOfMonth(for: range.start)

        while month <= range.end {
            let end = min(calendar.endOfMonth(for: month), range.end)
            let values = FinanceCalculator.incomeAndExpenses(
                transactions: transactions,
                from: month,
                to: end
            )
            result.append(
                ProgressCashFlowPoint(
                    label: monthLabel(month, includeYear: false),
                    income: values.income,
                    expenses: values.expenses
                )
            )
            guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
            month = next
        }
        return result
    }

    private func allTimeCashFlowPoints(range: DateInterval) -> [ProgressCashFlowPoint] {
        let startMonth = calendar.startOfMonth(for: range.start)
        let endMonth = calendar.startOfMonth(for: range.end)
        let months = (calendar.dateComponents([.month], from: startMonth, to: endMonth).month ?? 0) + 1

        if months <= 18 {
            var result: [ProgressCashFlowPoint] = []
            var month = startMonth

            while month <= range.end {
                let end = min(calendar.endOfMonth(for: month), range.end)
                let values = FinanceCalculator.incomeAndExpenses(
                    transactions: transactions,
                    from: month,
                    to: end
                )
                result.append(
                    ProgressCashFlowPoint(
                        label: monthLabel(month, includeYear: true),
                        income: values.income,
                        expenses: values.expenses
                    )
                )
                guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
                month = next
            }
            return result
        }

        var result: [ProgressCashFlowPoint] = []
        var year = startOfYear(for: range.start)

        while year <= range.end {
            let end = min(endOfYear(for: year), range.end)
            let values = FinanceCalculator.incomeAndExpenses(
                transactions: transactions,
                from: year,
                to: end
            )
            result.append(
                ProgressCashFlowPoint(
                    label: yearLabel(year),
                    income: values.income,
                    expenses: values.expenses
                )
            )
            guard let next = calendar.date(byAdding: .year, value: 1, to: year) else { break }
            year = next
        }
        return result
    }

    private func startOfYear(for date: Date) -> Date {
        let components = calendar.dateComponents([.year], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    private func endOfYear(for date: Date) -> Date {
        let start = startOfYear(for: date)
        return calendar.date(
            byAdding: DateComponents(year: 1, second: -1),
            to: start
        ) ?? date
    }

    private func dayLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.dateFormat = "d."
        return formatter.string(from: date)
    }

    private func weekLabel(from start: Date, to end: Date) -> String {
        let startDay = calendar.component(.day, from: start)
        let endDay = calendar.component(.day, from: end)
        return "\(startDay).-\(endDay)."
    }

    private func monthLabel(_ date: Date, includeYear: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.dateFormat = includeYear ? "MMM yy" : "MMM"
        return formatter.string(from: date).capitalized
    }

    private func yearLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "sl_SI")
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }
}
