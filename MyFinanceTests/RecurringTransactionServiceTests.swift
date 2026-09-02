import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class RecurringTransactionServiceTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testMonthlySchedulePreservesThirtyFirstAcrossShortMonth() {
        let anchor = date(2027, 1, 31)
        let february = RecurringTransactionService.nextDate(
            after: anchor,
            anchorDate: anchor,
            frequency: .monthly,
            calendar: calendar
        )
        let march = RecurringTransactionService.nextDate(
            after: february,
            anchorDate: anchor,
            frequency: .monthly,
            calendar: calendar
        )

        XCTAssertEqual(february, date(2027, 2, 28))
        XCTAssertEqual(march, date(2027, 3, 31))
    }

    func testYearlyLeapDayFallsBackToLastDayOfFebruary() {
        let anchor = date(2028, 2, 29)
        let next = RecurringTransactionService.nextDate(
            after: anchor,
            anchorDate: anchor,
            frequency: .yearly,
            calendar: calendar
        )

        XCTAssertEqual(next, date(2029, 2, 28))
    }

    func testDueRulesIgnorePausedAndFutureRules() {
        let account = Account(name: "TRR", type: .checking, createdAt: date(2026, 1, 1))
        let category = Category(name: "Naročnine", icon: "repeat", type: .expense)

        let due = RecurringTransaction(
            type: .expense,
            amount: 12,
            frequency: .monthly,
            anchorDate: date(2026, 8, 1),
            nextDueDate: date(2026, 8, 19),
            account: account,
            category: category
        )
        let future = RecurringTransaction(
            type: .expense,
            amount: 12,
            frequency: .monthly,
            anchorDate: date(2026, 8, 20),
            nextDueDate: date(2026, 8, 20),
            account: account,
            category: category
        )
        let paused = RecurringTransaction(
            type: .expense,
            amount: 12,
            frequency: .monthly,
            anchorDate: date(2026, 8, 19),
            nextDueDate: date(2026, 8, 19),
            isActive: false,
            account: account,
            category: category
        )

        let result = RecurringTransactionService.dueRules(
            [future, paused, due],
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertEqual(result.map(\.id), [due.id])
    }

    func testConfirmCreatesTransactionAndAdvancesScheduleAtomically() throws {
        let schema = Schema([
            Account.self,
            Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext

        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let category = Category(
            name: "Naročnine",
            icon: "repeat",
            type: .expense
        )
        let rule = RecurringTransaction(
            type: .expense,
            amount: 14.99,
            note: "Netflix",
            frequency: .monthly,
            anchorDate: date(2026, 8, 19),
            nextDueDate: date(2026, 8, 19),
            account: account,
            category: category
        )

        context.insert(account)
        context.insert(category)
        context.insert(rule)
        try context.save()

        let transaction = try RecurringTransactionService.confirmNextOccurrence(
            for: rule,
            context: context,
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertEqual(transaction.type, .expense)
        XCTAssertEqual(transaction.amount, Decimal(string: "14.99")!)
        XCTAssertEqual(transaction.note, "Netflix")
        XCTAssertEqual(transaction.account?.id, account.id)
        XCTAssertEqual(transaction.category?.id, category.id)
        XCTAssertEqual(transaction.date, date(2026, 8, 19))
        XCTAssertEqual(rule.lastGeneratedDate, date(2026, 8, 19))
        XCTAssertEqual(rule.nextDueDate, date(2026, 9, 19))

        let storedTransactions = try context.fetch(FetchDescriptor<FinanceTransaction>())
        XCTAssertEqual(storedTransactions.count, 1)
        XCTAssertEqual(storedTransactions.first?.id, transaction.id)
    }

    func testSkipAdvancesScheduleWithoutCreatingTransaction() throws {
        let schema = Schema([
            Account.self,
            Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext

        let account = Account(name: "TRR", type: .checking, createdAt: date(2026, 1, 1))
        let category = Category(name: "Naročnine", icon: "repeat", type: .expense)
        let rule = RecurringTransaction(
            type: .expense,
            amount: 9.99,
            frequency: .monthly,
            anchorDate: date(2026, 8, 19),
            nextDueDate: date(2026, 8, 19),
            account: account,
            category: category
        )

        context.insert(account)
        context.insert(category)
        context.insert(rule)
        try context.save()

        try RecurringTransactionService.skipNextOccurrence(
            for: rule,
            context: context,
            asOf: date(2026, 8, 19),
            calendar: calendar
        )

        XCTAssertEqual(rule.nextDueDate, date(2026, 9, 19))
        XCTAssertNil(rule.lastGeneratedDate)
        XCTAssertTrue(try context.fetch(FetchDescriptor<FinanceTransaction>()).isEmpty)
    }

    func testBackupPayloadIncludesRecurringTransactionsInCurrentPayloadVersion() throws {
        let account = Account(name: "TRR", type: .checking, createdAt: date(2026, 1, 1))
        let category = Category(name: "Plača", icon: "briefcase", type: .income)
        let rule = RecurringTransaction(
            type: .income,
            amount: 2_500,
            note: "Plača",
            frequency: .monthly,
            anchorDate: date(2026, 9, 1),
            nextDueDate: date(2026, 9, 1),
            account: account,
            category: category
        )

        let data = try BackupService.makePayloadData(
            accounts: [account],
            categories: [category],
            transactions: [],
            snapshots: [],
            recurringTransactions: [rule]
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 6)
        XCTAssertEqual(payload.recurringTransactions?.count, 1)
        XCTAssertEqual(payload.recurringTransactions?.first?.id, rule.id)
        XCTAssertEqual(payload.recurringTransactions?.first?.frequencyRawValue, RecurrenceFrequency.monthly.rawValue)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(
            from: DateComponents(
                timeZone: TimeZone(secondsFromGMT: 0),
                year: year,
                month: month,
                day: day
            )
        )!
    }
}
