import XCTest
@testable import MyFinance

final class DataIntegrityServiceTests: XCTestCase {
    func testAccountDependenciesIncludeSourceAndDestinationTransfers() {
        let source = Account(name: "TRR", type: .checking)
        let destination = Account(name: "Varčevanje", type: .savings)
        let transfer = FinanceTransaction(
            type: .transfer,
            amount: 250,
            account: source,
            transferAccount: destination
        )

        let sourceSummary = summary(for: source, transactions: [transfer])
        let destinationSummary = summary(for: destination, transactions: [transfer])

        XCTAssertEqual(sourceSummary.transactionCount, 1)
        XCTAssertEqual(destinationSummary.transactionCount, 1)
        XCTAssertTrue(sourceSummary.hasDependencies)
        XCTAssertTrue(destinationSummary.hasDependencies)
    }

    func testAccountDependenciesIncludeSnapshotsRecurringRulesAndGoals() {
        let account = Account(name: "Varčevanje", type: .savings)
        let snapshot = BalanceSnapshot(account: account, balance: 1_000)
        let category = Category(name: "Plača", icon: "briefcase", type: .income)
        let recurring = RecurringTransaction(
            type: .income,
            amount: 2_000,
            frequency: .monthly,
            anchorDate: .now,
            account: account,
            category: category
        )
        let goal = FinancialGoal(
            name: "Rezerva",
            targetAmount: 10_000,
            trackingMode: .accountBalance,
            linkedAccount: account
        )

        let result = DataIntegrityService.dependencies(
            for: account,
            transactions: [],
            snapshots: [snapshot],
            recurringTransactions: [recurring],
            goals: [goal]
        )

        XCTAssertEqual(result.snapshotCount, 1)
        XCTAssertEqual(result.recurringTransactionCount, 1)
        XCTAssertEqual(result.goalCount, 1)
        XCTAssertTrue(result.hasDependencies)
    }


    func testAccountDependenciesIncludeLinkedHoldings() {
        let account = Account(name: "Broker", type: .investments)
        let holding = Holding(
            name: "ETF",
            symbol: "VWCE",
            type: .etf,
            currentPrice: 100,
            account: account
        )

        let result = DataIntegrityService.dependencies(
            for: account,
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            holdings: [holding]
        )

        XCTAssertEqual(result.holdingCount, 1)
        XCTAssertTrue(result.hasDependencies)
    }

    func testAccountDependenciesIncludeInvestmentSettlementHistory() {
        let account = Account(name: "Broker", type: .investments)
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100, account: account)
        let settlement = InvestmentTransaction(
            type: .buy,
            quantity: 1,
            pricePerUnit: 100,
            holding: holding,
            settlementMode: .cashAccount,
            account: account
        )

        let result = DataIntegrityService.dependencies(
            for: account,
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            holdings: [],
            investmentTransactions: [settlement]
        )

        XCTAssertEqual(result.investmentTransactionCount, 1)
        XCTAssertTrue(result.hasDependencies)
    }

    func testEmptyAccountHasNoDependencies() {
        let account = Account(name: "Prazen", type: .cash)
        XCTAssertFalse(summary(for: account).hasDependencies)
    }

    func testCategoryDependenciesIncludeTransactionsAndRecurringRules() {
        let account = Account(name: "TRR", type: .checking)
        let category = Category(name: "Hrana", icon: "fork.knife", type: .expense)
        let transaction = FinanceTransaction(
            type: .expense,
            amount: 20,
            account: account,
            category: category
        )
        let recurring = RecurringTransaction(
            type: .expense,
            amount: 15,
            frequency: .monthly,
            anchorDate: .now,
            account: account,
            category: category
        )

        let result = DataIntegrityService.dependencies(
            for: category,
            transactions: [transaction],
            recurringTransactions: [recurring]
        )

        XCTAssertEqual(result.transactionCount, 1)
        XCTAssertEqual(result.recurringTransactionCount, 1)
        XCTAssertTrue(result.hasDependencies)
    }

    func testUnusedCategoryHasNoDependencies() {
        let category = Category(name: "Novo", icon: "tag", type: .expense)
        let result = DataIntegrityService.dependencies(
            for: category,
            transactions: [],
            recurringTransactions: []
        )

        XCTAssertFalse(result.hasDependencies)
    }

    private func summary(
        for account: Account,
        transactions: [FinanceTransaction] = []
    ) -> AccountDependencySummary {
        DataIntegrityService.dependencies(
            for: account,
            transactions: transactions,
            snapshots: [],
            recurringTransactions: [],
            goals: []
        )
    }
}
