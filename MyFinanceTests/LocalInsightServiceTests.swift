import Foundation
import XCTest

@testable import MyFinance

final class LocalInsightServiceTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testNoDataProducesAvailabilityInsight() {
        let analytics = makeAnalytics(
            transactions: [],
            period: .month,
            selectedDate: date(2026, 8, 20),
            now: date(2026, 8, 20)
        )

        let insights = LocalInsightService.makeInsights(
            analytics: analytics,
            goals: []
        )

        XCTAssertEqual(insights.first?.kind, .dataAvailability)
        XCTAssertEqual(insights.first?.tone, .neutral)
    }

    func testNegativeCashFlowIsPrioritized() {
        let account = makeAccount()
        let incomeCategory = Category(name: "Plača", icon: "banknote", type: .income)
        let expenseCategory = Category(name: "Hrana", icon: "fork.knife", type: .expense)
        let transactions = [
            FinanceTransaction(
                type: .income,
                amount: 1_000,
                date: date(2026, 8, 5),
                account: account,
                category: incomeCategory
            ),
            FinanceTransaction(
                type: .expense,
                amount: 1_300,
                date: date(2026, 8, 10),
                account: account,
                category: expenseCategory
            ),
        ]
        let analytics = makeAnalytics(
            account: account,
            transactions: transactions,
            period: .month,
            selectedDate: date(2026, 8, 20),
            now: date(2026, 8, 20)
        )

        let insights = LocalInsightService.makeInsights(
            analytics: analytics,
            goals: []
        )

        XCTAssertEqual(insights.first?.kind, .cashFlow)
        XCTAssertEqual(insights.first?.tone, .negative)
    }

    func testCurrentMonthUsesComparablePartOfPreviousMonth() {
        let account = makeAccount()
        let category = Category(name: "Hrana", icon: "fork.knife", type: .expense)
        let transactions = [
            FinanceTransaction(
                type: .expense,
                amount: 100,
                date: date(2026, 7, 10),
                account: account,
                category: category
            ),
            FinanceTransaction(
                type: .expense,
                amount: 50,
                date: date(2026, 7, 25),
                account: account,
                category: category
            ),
            FinanceTransaction(
                type: .expense,
                amount: 150,
                date: date(2026, 8, 10),
                account: account,
                category: category
            ),
        ]
        let analytics = makeAnalytics(
            account: account,
            transactions: transactions,
            period: .month,
            selectedDate: date(2026, 8, 20),
            now: date(2026, 8, 20)
        )

        XCTAssertEqual(analytics.previousComparison?.cashFlow.expenses, 100)

        let insights = LocalInsightService.makeInsights(
            analytics: analytics,
            goals: []
        )
        let spendingInsight = insights.first { $0.kind == .spendingTrend }

        XCTAssertEqual(spendingInsight?.tone, .attention)
    }

    func testLargestCategoryIncreaseCreatesCategoryTrendInsight() {
        let account = makeAccount()
        let food = Category(name: "Hrana", icon: "fork.knife", type: .expense)
        let transport = Category(name: "Prevoz", icon: "car", type: .expense)
        let transactions = [
            FinanceTransaction(
                type: .expense,
                amount: 100,
                date: date(2026, 7, 10),
                account: account,
                category: food
            ),
            FinanceTransaction(
                type: .expense,
                amount: 100,
                date: date(2026, 7, 12),
                account: account,
                category: transport
            ),
            FinanceTransaction(
                type: .expense,
                amount: 130,
                date: date(2026, 8, 10),
                account: account,
                category: food
            ),
            FinanceTransaction(
                type: .expense,
                amount: 260,
                date: date(2026, 8, 12),
                account: account,
                category: transport
            ),
        ]
        let analytics = makeAnalytics(
            account: account,
            transactions: transactions,
            period: .month,
            selectedDate: date(2026, 8, 20),
            now: date(2026, 8, 20)
        )

        let insights = LocalInsightService.makeInsights(
            analytics: analytics,
            goals: []
        )
        let categoryInsight = insights.first { $0.kind == .categoryTrend }

        XCTAssertEqual(categoryInsight?.tone, .attention)
        XCTAssertTrue(categoryInsight?.title.contains("Prevoz") == true)
    }

    func testOverdueGoalAppearsOnlyForCurrentPeriod() {
        let account = makeAccount()
        let category = Category(name: "Plača", icon: "banknote", type: .income)
        let transactions = [
            FinanceTransaction(
                type: .income,
                amount: 1_000,
                date: date(2026, 8, 5),
                account: account,
                category: category
            )
        ]
        let goal = FinancialGoal(
            name: "Rezerva",
            targetAmount: 10_000,
            manualCurrentAmount: 1_000,
            targetDate: date(2026, 7, 1)
        )

        let currentAnalytics = makeAnalytics(
            account: account,
            transactions: transactions,
            period: .month,
            selectedDate: date(2026, 8, 20),
            now: date(2026, 8, 20)
        )
        let historicalAnalytics = makeAnalytics(
            account: account,
            transactions: transactions,
            period: .month,
            selectedDate: date(2026, 7, 15),
            now: date(2026, 8, 20)
        )

        let currentInsights = LocalInsightService.makeInsights(
            analytics: currentAnalytics,
            goals: [goal]
        )
        let historicalInsights = LocalInsightService.makeInsights(
            analytics: historicalAnalytics,
            goals: [goal]
        )

        XCTAssertTrue(currentInsights.contains { $0.kind == .goal })
        XCTAssertFalse(historicalInsights.contains { $0.kind == .goal })
    }

    func testAllTimePeriodIncludesAverageMonthlySpending() {
        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 0,
            createdAt: date(2026, 1, 1)
        )
        let category = Category(name: "Hrana", icon: "fork.knife", type: .expense)
        let transactions = [
            FinanceTransaction(
                type: .expense,
                amount: 100,
                date: date(2026, 1, 10),
                account: account,
                category: category
            ),
            FinanceTransaction(
                type: .expense,
                amount: 200,
                date: date(2026, 2, 10),
                account: account,
                category: category
            ),
            FinanceTransaction(
                type: .expense,
                amount: 300,
                date: date(2026, 3, 10),
                account: account,
                category: category
            ),
        ]
        let analytics = makeAnalytics(
            account: account,
            transactions: transactions,
            period: .all,
            selectedDate: date(2026, 3, 31),
            now: date(2026, 3, 31)
        )

        let insights = LocalInsightService.makeInsights(
            analytics: analytics,
            goals: []
        )

        XCTAssertTrue(insights.contains { $0.kind == .averageSpending })
    }

    private func makeAnalytics(
        account: Account? = nil,
        transactions: [FinanceTransaction],
        period: ProgressPeriod,
        selectedDate: Date,
        now: Date
    ) -> ProgressAnalytics {
        let account = account ?? makeAccount()

        return ProgressAnalytics(
            accounts: [account],
            transactions: transactions,
            period: period,
            selectedDate: selectedDate,
            baseCurrency: "EUR",
            now: now,
            calendar: calendar
        )
    }

    private func makeAccount() -> Account {
        Account(
            name: "TRR",
            type: .checking,
            openingBalance: 0,
            createdAt: date(2026, 1, 1)
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(
            from: DateComponents(
                timeZone: TimeZone(secondsFromGMT: 0),
                year: year,
                month: month,
                day: day,
                hour: 12
            )
        )!
    }
}
