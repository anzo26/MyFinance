import Foundation

struct AccountDependencySummary: Equatable {
    let transactionCount: Int
    let snapshotCount: Int
    let recurringTransactionCount: Int
    let goalCount: Int
    let holdingCount: Int
    let investmentTransactionCount: Int

    var hasDependencies: Bool {
        transactionCount > 0
            || snapshotCount > 0
            || recurringTransactionCount > 0
            || goalCount > 0
            || holdingCount > 0
            || investmentTransactionCount > 0
    }
}

struct CategoryDependencySummary: Equatable {
    let transactionCount: Int
    let recurringTransactionCount: Int

    var hasDependencies: Bool {
        transactionCount > 0 || recurringTransactionCount > 0
    }
}

enum DataIntegrityService {
    static func dependencies(
        for account: Account,
        transactions: [FinanceTransaction],
        snapshots: [BalanceSnapshot],
        recurringTransactions: [RecurringTransaction],
        goals: [FinancialGoal],
        holdings: [Holding] = [],
        investmentTransactions: [InvestmentTransaction] = []
    ) -> AccountDependencySummary {
        AccountDependencySummary(
            transactionCount: transactions.filter {
                $0.account?.id == account.id || $0.transferAccount?.id == account.id
            }.count,
            snapshotCount: snapshots.filter { $0.account?.id == account.id }.count,
            recurringTransactionCount: recurringTransactions.filter {
                $0.account?.id == account.id || $0.transferAccount?.id == account.id
            }.count,
            goalCount: goals.filter { $0.linkedAccount?.id == account.id }.count,
            holdingCount: holdings.filter { $0.account?.id == account.id }.count,
            investmentTransactionCount: investmentTransactions.filter {
                $0.account?.id == account.id
            }.count
        )
    }

    static func dependencies(
        for category: Category,
        transactions: [FinanceTransaction],
        recurringTransactions: [RecurringTransaction]
    ) -> CategoryDependencySummary {
        CategoryDependencySummary(
            transactionCount: transactions.filter { $0.category?.id == category.id }.count,
            recurringTransactionCount: recurringTransactions.filter {
                $0.category?.id == category.id
            }.count
        )
    }
}
