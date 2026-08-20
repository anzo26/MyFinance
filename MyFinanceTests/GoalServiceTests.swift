import Foundation
import XCTest
@testable import MyFinance

final class GoalServiceTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testManualGoalUsesStoredProgress() {
        let goal = FinancialGoal(
            name: "Rezerva",
            targetAmount: 10_000,
            manualCurrentAmount: 2_500,
            trackingMode: .manual
        )

        let snapshot = GoalService.snapshot(
            for: goal,
            transactions: [],
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.currentAmount, 2_500)
        XCTAssertEqual(snapshot.remainingAmount, 7_500)
        XCTAssertEqual(snapshot.progressPercent, 25)
        XCTAssertFalse(snapshot.isCompleted)
    }

    func testAccountGoalUsesCalculatedAccountBalance() {
        let account = Account(
            name: "Varčevanje",
            type: .savings,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let category = Category(name: "Plača", icon: "banknote", type: .income)
        let transactions = [
            FinanceTransaction(
                type: .income,
                amount: 500,
                date: date(2026, 2, 1),
                account: account,
                category: category
            ),
            FinanceTransaction(
                type: .expense,
                amount: 200,
                date: date(2026, 3, 1),
                account: account,
                category: Category(name: "Drugo", icon: "square.grid.2x2", type: .expense)
            )
        ]
        let goal = FinancialGoal(
            name: "Rezerva",
            targetAmount: 2_000,
            trackingMode: .accountBalance,
            linkedAccount: account
        )

        let snapshot = GoalService.snapshot(
            for: goal,
            transactions: transactions,
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.currentAmount, 1_300)
        XCTAssertEqual(snapshot.remainingAmount, 700)
        XCTAssertEqual(snapshot.progressPercent, 65)
    }

    func testProgressIsClampedAtOneHundredPercent() {
        let goal = FinancialGoal(
            name: "Dopust",
            targetAmount: 1_000,
            manualCurrentAmount: 1_400
        )

        let snapshot = GoalService.snapshot(for: goal, transactions: [])

        XCTAssertEqual(snapshot.progressFraction, 1)
        XCTAssertEqual(snapshot.progressPercent, 100)
        XCTAssertEqual(snapshot.remainingAmount, 0)
        XCTAssertTrue(snapshot.isCompleted)
    }

    func testMilestonesReflectCurrentProgress() {
        let goal = FinancialGoal(
            name: "Avto",
            targetAmount: 20_000,
            manualCurrentAmount: 11_000
        )

        let milestones = GoalService.milestones(for: goal, transactions: [])

        XCTAssertEqual(milestones.map(\.percent), [25, 50, 75, 100])
        XCTAssertEqual(milestones.map(\.isReached), [true, true, false, false])
    }

    func testMonthlyContributionUsesRemainingAmountAndDeadline() {
        let goal = FinancialGoal(
            name: "Rezerva",
            targetAmount: 12_000,
            manualCurrentAmount: 6_000,
            targetDate: date(2027, 2, 19)
        )

        let monthly = GoalService.requiredMonthlyContribution(
            for: goal,
            transactions: [],
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertEqual(monthly, 1_000)
    }

    func testPastDeadlineIsMarkedOverdueWhenGoalIsIncomplete() {
        let goal = FinancialGoal(
            name: "Dopust",
            targetAmount: 2_000,
            manualCurrentAmount: 500,
            targetDate: date(2026, 7, 1)
        )

        let snapshot = GoalService.snapshot(
            for: goal,
            transactions: [],
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertTrue(snapshot.isOverdue)
        XCTAssertNil(
            GoalService.requiredMonthlyContribution(
                for: goal,
                transactions: [],
                asOf: date(2026, 8, 19),
                calendar: calendar
            )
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
