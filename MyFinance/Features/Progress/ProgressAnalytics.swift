import Foundation
import SwiftUI

final class ProgressAnalytics {
    let accounts: [Account]
    let transactions: [FinanceTransaction]
    let period: ProgressPeriod
    let selectedDate: Date
    let baseCurrency: String
    let now: Date
    let calendar: Calendar

    init(
        accounts: [Account],
        transactions: [FinanceTransaction],
        period: ProgressPeriod,
        selectedDate: Date,
        baseCurrency: String,
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        self.accounts = accounts
        self.transactions = transactions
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

    lazy var totalSpending: Decimal = spending.reduce(Decimal.zero) { $0 + $1.amount }

    lazy var netWorth: Decimal = FinanceCalculator.netWorth(
        accounts: accounts,
        transactions: transactions,
        upTo: periodRange.end,
        calendar: calendar
    )

    lazy var netWorthChange: Decimal = {
        let startNetWorth = FinanceCalculator.netWorth(
            accounts: accounts,
            transactions: transactions,
            upTo: periodRange.start.addingTimeInterval(-1),
            calendar: calendar
        )
        return netWorth - startNetWorth
    }()

    lazy var insight: ProgressInsight = makeInsight()
    lazy var periodTitle: String = makePeriodTitle()
    lazy var netWorthSubtitle: String = makeNetWorthSubtitle()
    lazy var canMoveForward: Bool = makeCanMoveForward()
    lazy var netWorthHistory: [ProgressNetWorthPoint] = makeNetWorthHistory(range: periodRange)
    lazy var cashFlowHistory: [ProgressCashFlowPoint] = makeCashFlowHistory(range: periodRange)

    private lazy var previousPeriodRange: DateInterval? = makePreviousPeriodRange()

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

    private func makePreviousPeriodRange() -> DateInterval? {
        switch period {
        case .month:
            guard let previousStart = calendar.date(byAdding: .month, value: -1, to: periodRange.start) else {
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
            guard let previousStart = calendar.date(byAdding: .year, value: -1, to: periodRange.start) else {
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
        case .month: return "Gibanje skozi izbrani mesec"
        case .year: return "Gibanje skozi izbrano leto"
        case .all: return "Dolgoročni razvoj premoženja"
        }
    }

    private var isCurrentPeriod: Bool {
        switch period {
        case .month:
            return calendar.isDate(selectedDate, equalTo: now, toGranularity: .month)
        case .year:
            return calendar.isDate(selectedDate, equalTo: now, toGranularity: .year)
        case .all:
            return true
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
        let accountDates = accounts.map(\.createdAt)
        let transactionDates = transactions.map(\.date)
        return (accountDates + transactionDates).min() ?? now
    }

    private func makeInsight() -> ProgressInsight {
        if period == .all {
            if cashFlow.income == 0 && cashFlow.expenses == 0 {
                return ProgressInsight(
                    icon: "lightbulb.fill",
                    title: "Vpogled",
                    message: "Dodaj nekaj transakcij, da se bodo tukaj prikazali tvoji dolgoročni finančni trendi.",
                    tint: Color.teal
                )
            }

            let resultText = MoneyFormatter.signedString(savings, currencyCode: baseCurrency)
            return ProgressInsight(
                icon: savings >= 0 ? "chart.line.uptrend.xyaxis" : "chart.line.downtrend.xyaxis",
                title: savings >= 0 ? "Pozitiven skupni rezultat" : "Negativen skupni rezultat",
                message: "V celotnem obdobju je razlika med prihodki in odhodki \(resultText).",
                tint: savings >= 0 ? Color.green : Color.red
            )
        }

        guard let previousRange = previousPeriodRange else {
            return ProgressInsight(
                icon: "lightbulb.fill",
                title: "Vpogled",
                message: "Dodaj nekaj transakcij, da se bodo tukaj prikazale primerjave med obdobji.",
                tint: Color.teal
            )
        }

        let previous = FinanceCalculator.incomeAndExpenses(
            transactions: transactions,
            from: previousRange.start,
            to: previousRange.end
        )
        let currentHasData = cashFlow.income > 0 || cashFlow.expenses > 0
        let previousHasData = previous.income > 0 || previous.expenses > 0

        guard currentHasData || previousHasData else {
            return ProgressInsight(
                icon: "lightbulb.fill",
                title: "Vpogled",
                message: "Ko boš dodal prihodke in odhodke, bo aplikacija tukaj primerjala tvoj napredek med obdobji.",
                tint: Color.teal
            )
        }

        guard previousHasData else {
            return ProgressInsight(
                icon: "chart.line.uptrend.xyaxis",
                title: "Prvi podatki za primerjavo",
                message: "Za izbrano obdobje imaš \(MoneyFormatter.string(cashFlow.income, currencyCode: baseCurrency)) prihodkov in \(MoneyFormatter.string(cashFlow.expenses, currencyCode: baseCurrency)) odhodkov.",
                tint: savings >= 0 ? Color.green : Color.red
            )
        }

        let difference = cashFlow.expenses - previous.expenses
        if difference > 0 {
            return ProgressInsight(
                icon: "arrow.up.right",
                title: "Poraba je višja",
                message: "V izbranem obdobju si porabil \(MoneyFormatter.string(difference, currencyCode: baseCurrency)) več kot v prejšnjem primerljivem obdobju.",
                tint: Color.red
            )
        }
        if difference < 0 {
            return ProgressInsight(
                icon: "arrow.down.right",
                title: "Poraba je nižja",
                message: "V izbranem obdobju si porabil \(MoneyFormatter.string(difference.magnitude, currencyCode: baseCurrency)) manj kot v prejšnjem primerljivem obdobju.",
                tint: Color.green
            )
        }

        return ProgressInsight(
            icon: "equal.circle.fill",
            title: "Poraba je stabilna",
            message: "Poraba je enaka kot v prejšnjem primerljivem obdobju.",
            tint: Color.teal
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
            let naturalEnd = calendar.date(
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
            result.append(netWorthPoint(date: valueDate, label: monthLabel(valueDate, includeYear: false)))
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
                result.append(netWorthPoint(date: valueDate, label: monthLabel(valueDate, includeYear: true)))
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
        ProgressNetWorthPoint(
            label: label,
            value: FinanceCalculator.netWorth(
                accounts: accounts,
                transactions: transactions,
                upTo: date,
                calendar: calendar
            )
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
        return calendar.date(byAdding: DateComponents(year: 1, second: -1), to: start) ?? date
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
