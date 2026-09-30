import SwiftData
import XCTest
@testable import MyFinance

final class FinanceCalculatorTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testBalanceNetWorthAndTransferRules() {
        let openedAt = date(2026, 8, 1, 12)
        let checking = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: openedAt
        )
        let savings = Account(
            name: "Varčevanje",
            type: .savings,
            openingBalance: 100,
            createdAt: openedAt
        )
        let salary = FinanceTransaction(
            type: .income,
            amount: 500,
            date: date(2026, 8, 2, 12),
            account: checking
        )
        let expense = FinanceTransaction(
            type: .expense,
            amount: 100,
            date: date(2026, 8, 3, 12),
            account: checking
        )
        let transfer = FinanceTransaction(
            type: .transfer,
            amount: 200,
            date: date(2026, 8, 4, 12),
            account: checking,
            transferAccount: savings
        )
        let transactions = [salary, expense, transfer]
        let cutoff = date(2026, 8, 5, 12)

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: checking,
                transactions: transactions,
                upTo: cutoff,
                calendar: calendar
            ),
            1_200
        )
        XCTAssertEqual(
            FinanceCalculator.balance(
                for: savings,
                transactions: transactions,
                upTo: cutoff,
                calendar: calendar
            ),
            300
        )
        XCTAssertEqual(
            FinanceCalculator.netWorth(
                accounts: [checking, savings],
                transactions: transactions,
                upTo: cutoff,
                calendar: calendar
            ),
            1_500
        )

        let cashFlow = FinanceCalculator.incomeAndExpenses(
            transactions: transactions,
            from: date(2026, 8, 1, 0),
            to: cutoff
        )
        XCTAssertEqual(cashFlow.income, 500)
        XCTAssertEqual(cashFlow.expenses, 100)
    }

    func testMultipleTransfersPreserveTotalNetWorth() {
        let openedAt = date(2026, 8, 1, 0)
        let checking = Account(name: "TRR", type: .checking, openingBalance: 1_000, createdAt: openedAt)
        let savings = Account(name: "Varčevanje", type: .savings, openingBalance: 500, createdAt: openedAt)
        let cash = Account(name: "Gotovina", type: .cash, openingBalance: 200, createdAt: openedAt)

        let firstTransfer = FinanceTransaction(
            type: .transfer,
            amount: 250,
            date: date(2026, 8, 2, 12),
            account: checking,
            transferAccount: savings
        )
        let secondTransfer = FinanceTransaction(
            type: .transfer,
            amount: 100,
            date: date(2026, 8, 3, 12),
            account: savings,
            transferAccount: cash
        )
        let transactions = [firstTransfer, secondTransfer]
        let cutoff = date(2026, 8, 4, 12)

        XCTAssertEqual(FinanceCalculator.balance(for: checking, transactions: transactions, upTo: cutoff, calendar: calendar), 750)
        XCTAssertEqual(FinanceCalculator.balance(for: savings, transactions: transactions, upTo: cutoff, calendar: calendar), 650)
        XCTAssertEqual(FinanceCalculator.balance(for: cash, transactions: transactions, upTo: cutoff, calendar: calendar), 300)
        XCTAssertEqual(
            FinanceCalculator.netWorth(
                accounts: [checking, savings, cash],
                transactions: transactions,
                upTo: cutoff,
                calendar: calendar
            ),
            1_700
        )
    }

    func testArchivedAccountRemainsPartOfNetWorthByDefault() {
        let account = Account(
            name: "Stari račun",
            type: .checking,
            openingBalance: 800,
            createdAt: date(2026, 1, 1, 12),
            isArchived: true
        )

        XCTAssertEqual(
            FinanceCalculator.netWorth(
                accounts: [account],
                transactions: [],
                upTo: date(2026, 8, 18, 12),
                calendar: calendar
            ),
            800
        )
        XCTAssertEqual(
            FinanceCalculator.netWorth(
                accounts: [account],
                transactions: [],
                upTo: date(2026, 8, 18, 12),
                includeArchived: false,
                calendar: calendar
            ),
            0
        )
    }

    func testFutureTransactionDoesNotAffectCurrentBalance() {
        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: Date.now.addingTimeInterval(-86_400)
        )
        let futureDate = Date.now.addingTimeInterval(86_400 * 5)
        let futureExpense = FinanceTransaction(
            type: .expense,
            amount: 400,
            date: futureDate,
            account: account
        )

        XCTAssertEqual(
            FinanceCalculator.balance(for: account, transactions: [futureExpense]),
            1_000
        )
        XCTAssertEqual(
            FinanceCalculator.balance(
                for: account,
                transactions: [futureExpense],
                upTo: futureDate,
                calendar: calendar
            ),
            600
        )
    }

    func testBalanceIsZeroBeforeAccountOpeningDay() {
        let openedAt = date(2026, 8, 10, 15)
        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 850,
            createdAt: openedAt
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: account,
                transactions: [],
                upTo: date(2026, 8, 9, 23),
                calendar: calendar
            ),
            0
        )
        XCTAssertEqual(
            FinanceCalculator.balance(
                for: account,
                transactions: [],
                upTo: date(2026, 8, 10, 0),
                calendar: calendar
            ),
            850
        )
    }

    func testTransactionsBeforeAccountOpeningDayAreIgnored() {
        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: date(2026, 8, 10, 15)
        )
        let invalidOldExpense = FinanceTransaction(
            type: .expense,
            amount: 400,
            date: date(2026, 8, 9, 12),
            account: account
        )
        let validExpense = FinanceTransaction(
            type: .expense,
            amount: 100,
            date: date(2026, 8, 10, 18),
            account: account
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: account,
                transactions: [invalidOldExpense, validExpense],
                upTo: date(2026, 8, 11, 12),
                calendar: calendar
            ),
            900
        )
    }

    func testMonthlyCashFlowDoesNotReadPastEndingDate() {
        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 0,
            createdAt: date(2026, 8, 1, 0)
        )
        let currentIncome = FinanceTransaction(
            type: .income,
            amount: 300,
            date: date(2026, 8, 10, 12),
            account: account
        )
        let laterIncome = FinanceTransaction(
            type: .income,
            amount: 900,
            date: date(2026, 8, 25, 12),
            account: account
        )

        let result = FinanceCalculator.monthlyCashFlow(
            transactions: [currentIncome, laterIncome],
            months: 1,
            endingAt: date(2026, 8, 18, 12),
            calendar: calendar
        )

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.income, 300)
        XCTAssertEqual(result.first?.expenses, 0)
    }

    func testMonthlyCashFlowSeparatesTransactionsAtMonthBoundary() {
        let account = Account(name: "TRR", type: .checking, createdAt: date(2026, 1, 1, 0))
        let januaryExpense = FinanceTransaction(
            type: .expense,
            amount: 40,
            date: date(2026, 1, 31, 23),
            account: account
        )
        let februaryExpense = FinanceTransaction(
            type: .expense,
            amount: 70,
            date: date(2026, 2, 1, 0),
            account: account
        )

        let result = FinanceCalculator.monthlyCashFlow(
            transactions: [januaryExpense, februaryExpense],
            months: 2,
            endingAt: date(2026, 2, 28, 12),
            calendar: calendar
        )

        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].month, date(2026, 1, 1, 0))
        XCTAssertEqual(result[0].expenses, 40)
        XCTAssertEqual(result[1].month, date(2026, 2, 1, 0))
        XCTAssertEqual(result[1].expenses, 70)
    }

    func testMonthlyCashFlowHandlesLeapDay() {
        let account = Account(name: "TRR", type: .checking, createdAt: date(2028, 1, 1, 0))
        let leapDayIncome = FinanceTransaction(
            type: .income,
            amount: 250,
            date: date(2028, 2, 29, 12),
            account: account
        )

        let result = FinanceCalculator.monthlyCashFlow(
            transactions: [leapDayIncome],
            months: 1,
            endingAt: date(2028, 2, 29, 23),
            calendar: calendar
        )

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].income, 250)
        XCTAssertEqual(result[0].expenses, 0)
    }

    func testCategorySpendingUsesStableIdentity() {
        let account = Account(
            name: "TRR",
            type: .checking,
            createdAt: date(2026, 8, 1, 0)
        )
        let category = Category(
            name: "Hrana",
            icon: "fork.knife",
            type: .expense
        )
        let expense = FinanceTransaction(
            type: .expense,
            amount: 50,
            date: date(2026, 8, 5, 12),
            account: account,
            category: category
        )

        let first = FinanceCalculator.categorySpending(
            transactions: [expense],
            from: date(2026, 8, 1, 0),
            to: date(2026, 8, 31, 23)
        )
        let second = FinanceCalculator.categorySpending(
            transactions: [expense],
            from: date(2026, 8, 1, 0),
            to: date(2026, 8, 31, 23)
        )

        XCTAssertEqual(first.first?.id, category.id.uuidString)
        XCTAssertEqual(first.first?.id, second.first?.id)
    }

    func testCategorySpendingAggregatesArchivedAndUncategorizedExpenses() {
        let account = Account(name: "TRR", type: .checking, createdAt: date(2026, 8, 1, 0))
        let archivedFood = Category(
            name: "Hrana",
            icon: "fork.knife",
            type: .expense,
            isArchived: true
        )
        let transactions = [
            FinanceTransaction(type: .expense, amount: 30, date: date(2026, 8, 2, 12), account: account, category: archivedFood),
            FinanceTransaction(type: .expense, amount: 20, date: date(2026, 8, 3, 12), account: account, category: archivedFood),
            FinanceTransaction(type: .expense, amount: 10, date: date(2026, 8, 4, 12), account: account),
            FinanceTransaction(type: .income, amount: 999, date: date(2026, 8, 5, 12), account: account)
        ]

        let result = FinanceCalculator.categorySpending(
            transactions: transactions,
            from: date(2026, 8, 1, 0),
            to: date(2026, 8, 31, 23)
        )

        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].name, "Hrana")
        XCTAssertEqual(result[0].amount, 50)
        XCTAssertEqual(result[1].name, "Brez kategorije")
        XCTAssertEqual(result[1].amount, 10)
    }

    func testCategoryIncomeAggregatesIncomeAndIgnoresExpenses() {
        let account = Account(name: "TRR", type: .checking, createdAt: date(2026, 8, 1, 0))
        let salary = Category(
            name: "Plača",
            icon: "banknote",
            type: .income
        )
        let transactions = [
            FinanceTransaction(type: .income, amount: 1_200, date: date(2026, 8, 2, 12), account: account, category: salary),
            FinanceTransaction(type: .income, amount: 300, date: date(2026, 8, 3, 12), account: account, category: salary),
            FinanceTransaction(type: .income, amount: 100, date: date(2026, 8, 4, 12), account: account),
            FinanceTransaction(type: .expense, amount: 999, date: date(2026, 8, 5, 12), account: account)
        ]

        let result = FinanceCalculator.categoryIncome(
            transactions: transactions,
            from: date(2026, 8, 1, 0),
            to: date(2026, 8, 31, 23)
        )

        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].name, "Plača")
        XCTAssertEqual(result[0].amount, 1_500)
        XCTAssertEqual(result[1].name, "Brez kategorije")
        XCTAssertEqual(result[1].amount, 100)
    }

    func testSavingsRateHandlesNoIncomeAndExactPercentage() {
        XCTAssertNil(FinanceCalculator.savingsRate(income: 0, expenses: 100))
        XCTAssertNil(FinanceCalculator.savingsRate(income: -100, expenses: 20))
        XCTAssertEqual(FinanceCalculator.savingsRate(income: 1_000, expenses: 750), 25)
    }

    func testTransactionAmountIsStoredAsPositiveMagnitude() {
        let transaction = FinanceTransaction(type: .expense, amount: -42.75)
        XCTAssertEqual(transaction.amount, Decimal(string: "42.75")!)
    }

    func testSettledInvestmentTradesChangeBrokerCashButNotIncomeOrExpenses() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1, 0)
        )
        let holding = Holding(
            name: "ETF",
            type: .etf,
            currentPrice: 120,
            account: broker
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 90,
            fee: 5,
            date: date(2026, 1, 10, 12),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )
        let sell = InvestmentTransaction(
            type: .sell,
            quantity: 2,
            pricePerUnit: 120,
            fee: 5,
            date: date(2026, 2, 10, 12),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: broker,
                transactions: [],
                investmentTransactions: [buy, sell],
                upTo: date(2026, 3, 1, 12),
                calendar: calendar
            ),
            330
        )

        let cashFlow = FinanceCalculator.incomeAndExpenses(
            transactions: [],
            from: date(2026, 1, 1, 0),
            to: date(2026, 3, 1, 12)
        )
        XCTAssertEqual(cashFlow.income, 0)
        XCTAssertEqual(cashFlow.expenses, 0)
    }

    func testExternalInvestmentTradeDoesNotChangeBrokerCash() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1, 0)
        )
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100, account: broker)
        let importedBuy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 90,
            date: date(2026, 1, 10, 12),
            holding: holding,
            settlementMode: .external
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: broker,
                transactions: [],
                investmentTransactions: [importedBuy],
                upTo: date(2026, 2, 1, 12),
                calendar: calendar
            ),
            1_000
        )
    }

    func testExcludingEditedInvestmentTradeReturnsPreTradeCashBalance() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1, 0)
        )
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100, account: broker)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 90,
            fee: 5,
            date: date(2026, 1, 10, 12),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: broker,
                transactions: [],
                investmentTransactions: [buy],
                upTo: date(2026, 1, 10, 12),
                excludingInvestmentTransactionID: buy.id,
                calendar: calendar
            ),
            1_000
        )
    }

    func testInvestmentAccountSnapshotOverridesEarlierLedgerAndKeepsLaterTransfer() {
        let checking = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 2_000,
            createdAt: date(2026, 1, 1, 0)
        )
        let investments = Account(
            name: "Investicije",
            type: .investments,
            openingBalance: 500,
            createdAt: date(2026, 1, 1, 0)
        )
        let firstTransfer = FinanceTransaction(
            type: .transfer,
            amount: 200,
            date: date(2026, 1, 10, 12),
            account: checking,
            transferAccount: investments
        )
        let manualValue = BalanceSnapshot(
            account: investments,
            date: date(2026, 1, 20, 12),
            balance: 760
        )
        let laterTransfer = FinanceTransaction(
            type: .transfer,
            amount: 100,
            date: date(2026, 1, 25, 12),
            account: checking,
            transferAccount: investments
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: investments,
                transactions: [firstTransfer, laterTransfer],
                snapshots: [manualValue],
                upTo: date(2026, 2, 1, 12),
                calendar: calendar
            ),
            860
        )
    }

    func testFutureInvestmentSnapshotDoesNotAffectEarlierBalance() {
        let investments = Account(
            name: "Investicije",
            type: .investments,
            openingBalance: 500,
            createdAt: date(2026, 1, 1, 0)
        )
        let futureValue = BalanceSnapshot(
            account: investments,
            date: date(2026, 2, 1, 12),
            balance: 900
        )

        XCTAssertEqual(
            FinanceCalculator.balance(
                for: investments,
                transactions: [],
                snapshots: [futureValue],
                upTo: date(2026, 1, 15, 12),
                calendar: calendar
            ),
            500
        )
    }

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int
    ) -> Date {
        calendar.date(
            from: DateComponents(
                timeZone: TimeZone(secondsFromGMT: 0),
                year: year,
                month: month,
                day: day,
                hour: hour
            )
        )!
    }
}

final class MoneyFormatterTests: XCTestCase {
    func testTinyNegativeAmountDoesNotRenderAsNegativeZero() {
        let value = Decimal(string: "-0.004")!
        XCTAssertFalse(MoneyFormatter.string(value, currencyCode: "EUR").contains("-"))
    }

    func testSignedTinyAmountDoesNotRenderAsPositiveOrNegativeZero() {
        let positive = Decimal(string: "0.004")!
        let negative = Decimal(string: "-0.004")!

        XCTAssertFalse(MoneyFormatter.signedString(positive, currencyCode: "EUR").hasPrefix("+"))
        XCTAssertFalse(MoneyFormatter.signedString(negative, currencyCode: "EUR").contains("-"))
    }
}

@MainActor
final class BackupServiceTests: XCTestCase {
    func testInvalidBackupIsRejectedBeforeCurrentDataChanges() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        let existing = Account(name: "Obstoječi TRR", type: .checking, openingBalance: 500)
        context.insert(existing)
        try context.save()

        let invalidPayload = BackupPayload(
            version: 1,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [
                BackupTransaction(
                    id: UUID(),
                    typeRawValue: TransactionType.expense.rawValue,
                    amount: 10,
                    date: .now,
                    note: "",
                    accountID: UUID(),
                    transferAccountID: nil,
                    categoryID: nil,
                    createdAt: .now,
                    updatedAt: .now
                )
            ],
            snapshots: []
        )

        XCTAssertThrowsError(try BackupService.restore(payload: invalidPayload, context: context))

        let accounts = try context.fetch(FetchDescriptor<Account>())
        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(accounts.first?.id, existing.id)
    }

    func testValidBackupRestoreReplacesExistingData() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        context.insert(Account(name: "Star račun", type: .checking, openingBalance: 100))
        try context.save()

        let restoredID = UUID()
        let payload = BackupPayload(
            version: 1,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: restoredID,
                    name: "Obnovljen račun",
                    typeRawValue: AccountType.savings.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 900,
                    createdAt: .now,
                    sortOrder: 0,
                    isArchived: false
                )
            ],
            categories: [],
            transactions: [],
            snapshots: []
        )

        try BackupService.restore(payload: payload, context: context)

        let accounts = try context.fetch(FetchDescriptor<Account>())
        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(accounts.first?.id, restoredID)
        XCTAssertEqual(accounts.first?.openingBalance, 900)
    }
}
