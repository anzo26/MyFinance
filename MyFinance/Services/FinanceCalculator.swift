import Foundation

struct MonthlyCashFlow: Identifiable {
    let month: Date
    let income: Decimal
    let expenses: Decimal

    var id: Date { month }
    var net: Decimal { income - expenses }
}

struct CategorySpending: Identifiable {
    let categoryID: UUID?
    let name: String
    let icon: String
    let colorKey: String?
    let amount: Decimal

    var id: String { categoryID?.uuidString ?? "uncategorized" }
}

struct NetWorthPoint: Identifiable {
    let date: Date
    let value: Decimal

    var id: Date { date }
}

enum FinanceCalculator {
    static func balance(
        for account: Account,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        snapshots: [BalanceSnapshot] = [],
        upTo date: Date? = nil,
        excludingInvestmentTransactionID: UUID? = nil,
        calendar: Calendar = .current
    ) -> Decimal {
        let cutoff = date ?? .now
        let accountStart = calendar.startOfDay(for: account.createdAt)

        guard cutoff >= accountStart else { return 0 }

        let latestSnapshot: BalanceSnapshot?
        if account.type == .investments {
            latestSnapshot = snapshots
                .filter {
                    $0.account?.id == account.id
                        && $0.date >= accountStart
                        && $0.date <= cutoff
                }
                .max { $0.date < $1.date }
        } else {
            latestSnapshot = nil
        }

        var result = latestSnapshot?.balance ?? account.openingBalance
        let ledgerStart = latestSnapshot?.date

        for transaction in transactions where
            transaction.date >= accountStart
                && transaction.date <= cutoff
                && (ledgerStart == nil || transaction.date > ledgerStart!)
        {
            result += transactionImpact(transaction, for: account)
        }

        for transaction in investmentTransactions where
            transaction.id != excludingInvestmentTransactionID
                && transaction.date >= accountStart
                && transaction.date <= cutoff
                && (ledgerStart == nil || transaction.date > ledgerStart!)
                && transaction.account?.id == account.id
                && transaction.settlementMode == .cashAccount
        {
            result += transaction.accountCashImpact
        }

        return result
    }

    static func netWorth(
        accounts: [Account],
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        snapshots: [BalanceSnapshot] = [],
        upTo date: Date? = nil,
        includeArchived: Bool = true,
        calendar: Calendar = .current
    ) -> Decimal {
        accounts
            .filter { includeArchived || !$0.isArchived }
            .reduce(Decimal.zero) { partial, account in
                partial + balance(
                    for: account,
                    transactions: transactions,
                    investmentTransactions: investmentTransactions,
                    snapshots: snapshots,
                    upTo: date,
                    calendar: calendar
                )
            }
    }

    static func investmentAccountHasManualValue(
        _ account: Account,
        snapshots: [BalanceSnapshot],
        upTo date: Date = .now
    ) -> Bool {
        guard account.type == .investments else { return false }
        return snapshots.contains { $0.account?.id == account.id && $0.date <= date }
    }

    private static func transactionImpact(
        _ transaction: FinanceTransaction,
        for account: Account
    ) -> Decimal {
        switch transaction.type {
        case .income:
            return transaction.account?.id == account.id ? transaction.amount : 0
        case .expense:
            return transaction.account?.id == account.id ? -transaction.amount : 0
        case .transfer:
            var result: Decimal = 0
            if transaction.account?.id == account.id {
                result -= transaction.amount
            }
            if transaction.transferAccount?.id == account.id {
                result += transaction.amount
            }
            return result
        }
    }

    static func incomeAndExpenses(
        transactions: [FinanceTransaction],
        from start: Date,
        to end: Date
    ) -> (income: Decimal, expenses: Decimal) {
        guard end >= start else { return (0, 0) }

        var income: Decimal = 0
        var expenses: Decimal = 0

        for transaction in transactions where transaction.date >= start && transaction.date <= end {
            switch transaction.type {
            case .income:
                income += transaction.amount
            case .expense:
                expenses += transaction.amount
            case .transfer:
                break
            }
        }

        return (income, expenses)
    }

    static func savingsRate(income: Decimal, expenses: Decimal) -> Double? {
        guard income > 0 else { return nil }
        return ((income - expenses) / income * 100).doubleValue
    }

    static func monthlyCashFlow(
        transactions: [FinanceTransaction],
        months: Int = 6,
        endingAt endDate: Date = .now,
        calendar: Calendar = .current
    ) -> [MonthlyCashFlow] {
        guard months > 0 else { return [] }
        let currentStart = calendar.startOfMonth(for: endDate)

        return (0..<months).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: currentStart) else {
                return nil
            }
            let end = min(calendar.endOfMonth(for: month), endDate)
            let values = incomeAndExpenses(transactions: transactions, from: month, to: end)
            return MonthlyCashFlow(month: month, income: values.income, expenses: values.expenses)
        }
    }

    static func categorySpending(
        transactions: [FinanceTransaction],
        from start: Date,
        to end: Date
    ) -> [CategorySpending] {
        categoryBreakdown(
            transactions: transactions,
            type: .expense,
            from: start,
            to: end
        )
    }

    static func categoryIncome(
        transactions: [FinanceTransaction],
        from start: Date,
        to end: Date
    ) -> [CategorySpending] {
        categoryBreakdown(
            transactions: transactions,
            type: .income,
            from: start,
            to: end
        )
    }

    private static func categoryBreakdown(
        transactions: [FinanceTransaction],
        type: TransactionType,
        from start: Date,
        to end: Date
    ) -> [CategorySpending] {
        let matchingTransactions = transactions.filter {
            $0.type == type && $0.date >= start && $0.date <= end
        }

        let grouped = Dictionary(grouping: matchingTransactions) { transaction in
            transaction.category?.id
        }

        return grouped.map { categoryID, items in
            let category = items.first?.category
            return CategorySpending(
                categoryID: categoryID,
                name: category?.name ?? "Brez kategorije",
                icon: category?.icon ?? "questionmark.circle",
                colorKey: category?.categoryColor.rawValue,
                amount: items.reduce(Decimal.zero) { $0 + $1.amount }
            )
        }
        .sorted {
            if $0.amount == $1.amount { return $0.name < $1.name }
            return $0.amount > $1.amount
        }
    }

    static func netWorthHistory(
        accounts: [Account],
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        months: Int = 6,
        endingAt endDate: Date = .now,
        calendar: Calendar = .current
    ) -> [NetWorthPoint] {
        guard months > 0 else { return [] }
        let currentStart = calendar.startOfMonth(for: endDate)

        return (0..<months).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: currentStart) else {
                return nil
            }
            let pointDate = offset == 0
                ? endDate
                : min(calendar.endOfMonth(for: month), endDate)

            return NetWorthPoint(
                date: pointDate,
                value: netWorth(
                    accounts: accounts,
                    transactions: transactions,
                    investmentTransactions: investmentTransactions,
                    upTo: pointDate,
                    calendar: calendar
                )
            )
        }
    }
}
