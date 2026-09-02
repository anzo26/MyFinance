import Foundation

enum InvestmentHistoricalPriceSource: String, Equatable {
    case snapshot
    case transaction
}

struct InvestmentHistoricalPrice: Equatable {
    let price: Decimal
    let date: Date
    let source: InvestmentHistoricalPriceSource
}

struct InvestmentHistoricalPortfolioSnapshot: Equatable {
    let date: Date
    let marketValue: Decimal
    let remainingCostBasis: Decimal
    let realizedProfitLoss: Decimal
    let unrealizedProfitLoss: Decimal
    let totalFees: Decimal
    let openPositionCount: Int
    let transactionFallbackCount: Int
    let unknownPriceCount: Int

    var totalProfitLoss: Decimal {
        realizedProfitLoss + unrealizedProfitLoss
    }

    var isComplete: Bool {
        unknownPriceCount == 0
    }
}

struct InvestmentHistoryPoint: Identifiable, Equatable {
    let date: Date
    let marketValue: Decimal?
    let remainingCostBasis: Decimal
    let totalProfitLoss: Decimal?
    let transactionFallbackCount: Int
    let unknownPriceCount: Int

    var id: Date { date }

    var isComplete: Bool {
        marketValue != nil && unknownPriceCount == 0
    }
}

enum InvestmentHistoryPeriod: String, CaseIterable, Identifiable {
    case oneMonth
    case threeMonths
    case oneYear
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .oneMonth: return "1 mesec"
        case .threeMonths: return "3 mesece"
        case .oneYear: return "1 leto"
        case .all: return "Vse"
        }
    }

    var shortTitle: String {
        switch self {
        case .oneMonth: return "1M"
        case .threeMonths: return "3M"
        case .oneYear: return "1L"
        case .all: return "Vse"
        }
    }
}

enum InvestmentHistory {
    private struct Index {
        let transactionsByHoldingID: [UUID: [InvestmentTransaction]]
        let snapshotsByHoldingID: [UUID: [HoldingPriceSnapshot]]
    }

    static func resolvedPrice(
        for holding: Holding,
        snapshots: [HoldingPriceSnapshot],
        transactions: [InvestmentTransaction],
        asOf date: Date,
        calendar: Calendar = .current
    ) -> InvestmentHistoricalPrice? {
        let explicit = snapshots
            .filter { $0.holding?.id == holding.id && $0.date <= date && $0.price > 0 }
            .max(by: snapshotObservationSort)
            .map {
                InvestmentHistoricalPrice(
                    price: $0.price,
                    date: $0.date,
                    source: .snapshot
                )
            }

        let trade = transactions
            .filter {
                $0.holding?.id == holding.id
                    && $0.date <= date
                    && $0.pricePerUnit > 0
            }
            .max(by: transactionObservationSort)
            .map {
                InvestmentHistoricalPrice(
                    price: $0.pricePerUnit,
                    date: $0.date,
                    source: .transaction
                )
            }

        switch (explicit, trade) {
        case (nil, nil):
            return nil
        case (let explicit?, nil):
            return explicit
        case (nil, let trade?):
            return trade
        case (let explicit?, let trade?):
            if calendar.isDate(explicit.date, inSameDayAs: trade.date) {
                return explicit
            }
            return explicit.date > trade.date ? explicit : trade
        }
    }

    static func portfolioSnapshot(
        holdings: [Holding],
        transactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        asOf date: Date,
        includedOnly: Bool = false,
        calendar: Calendar = .current
    ) throws -> InvestmentHistoricalPortfolioSnapshot {
        let index = makeIndex(transactions: transactions, priceSnapshots: priceSnapshots, asOf: date)
        return try portfolioSnapshot(
            holdings: holdings,
            index: index,
            asOf: date,
            includedOnly: includedOnly,
            calendar: calendar
        )
    }

    static func history(
        holdings: [Holding],
        transactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        period: InvestmentHistoryPeriod,
        endingAt endDate: Date = .now,
        calendar: Calendar = .current
    ) throws -> [InvestmentHistoryPoint] {
        let earliest = earliestRelevantDate(
            holdings: holdings,
            transactions: transactions,
            priceSnapshots: priceSnapshots,
            fallback: endDate
        )
        let startDate = startDate(
            for: period,
            earliest: earliest,
            endDate: endDate,
            calendar: calendar
        )
        let dates = sampleDates(
            period: period,
            startDate: startDate,
            endDate: endDate,
            calendar: calendar
        )
        let index = makeIndex(
            transactions: transactions,
            priceSnapshots: priceSnapshots,
            asOf: endDate
        )

        return try dates.map { date in
            let snapshot = try portfolioSnapshot(
                holdings: holdings,
                index: index,
                asOf: date,
                includedOnly: false,
                calendar: calendar
            )
            return InvestmentHistoryPoint(
                date: date,
                marketValue: snapshot.isComplete ? snapshot.marketValue : nil,
                remainingCostBasis: snapshot.remainingCostBasis,
                totalProfitLoss: snapshot.isComplete ? snapshot.totalProfitLoss : nil,
                transactionFallbackCount: snapshot.transactionFallbackCount,
                unknownPriceCount: snapshot.unknownPriceCount
            )
        }
    }

    static func financialNetWorth(
        accounts: [Account],
        financeTransactions: [FinanceTransaction],
        holdings: [Holding],
        investmentTransactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        asOf date: Date,
        calendar: Calendar = .current
    ) -> Decimal {
        let accountValue = FinanceCalculator.netWorth(
            accounts: accounts,
            transactions: financeTransactions,
            investmentTransactions: investmentTransactions,
            upTo: date,
            calendar: calendar
        )

        guard let portfolio = try? portfolioSnapshot(
            holdings: holdings,
            transactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            asOf: date,
            includedOnly: true,
            calendar: calendar
        ) else {
            return accountValue
        }

        // A valid open position always has at least one buy execution price, so
        // incomplete valuation indicates corrupted/incomplete history. Do not
        // invent a value in that case; preserve the known account component.
        guard portfolio.isComplete else { return accountValue }
        return accountValue + portfolio.marketValue
    }

    static func earliestRelevantDate(
        holdings: [Holding],
        transactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        fallback: Date = .now
    ) -> Date {
        let dates = transactions.map(\.date)
            + priceSnapshots.map(\.date)
            + holdings.map(\.createdAt)
        return dates.min() ?? fallback
    }

    private static func portfolioSnapshot(
        holdings: [Holding],
        index: Index,
        asOf date: Date,
        includedOnly: Bool,
        calendar: Calendar
    ) throws -> InvestmentHistoricalPortfolioSnapshot {
        var marketValue: Decimal = 0
        var remainingCostBasis: Decimal = 0
        var realizedProfitLoss: Decimal = 0
        var unrealizedProfitLoss: Decimal = 0
        var totalFees: Decimal = 0
        var openPositionCount = 0
        var transactionFallbackCount = 0
        var unknownPriceCount = 0

        for holding in holdings where !includedOnly || holding.isIncludedInNetWorth {
            let holdingTransactions = (index.transactionsByHoldingID[holding.id] ?? [])
                .filter { $0.date <= date }
            let baseSummary = try InvestmentCalculator.positionSummary(
                currentPrice: 0,
                transactions: holdingTransactions
            )

            remainingCostBasis += baseSummary.remainingCostBasis
            realizedProfitLoss += baseSummary.realizedProfitLoss
            totalFees += baseSummary.totalFees

            guard baseSummary.quantity > 0 else { continue }
            openPositionCount += 1

            let holdingSnapshots = index.snapshotsByHoldingID[holding.id] ?? []
            guard let price = resolvedPrice(
                for: holding,
                snapshots: holdingSnapshots,
                transactions: holdingTransactions,
                asOf: date,
                calendar: calendar
            ) else {
                unknownPriceCount += 1
                continue
            }

            if price.source == .transaction {
                transactionFallbackCount += 1
            }

            let position = try InvestmentCalculator.positionSummary(
                currentPrice: price.price,
                transactions: holdingTransactions
            )
            marketValue += position.marketValue
            unrealizedProfitLoss += position.unrealizedProfitLoss
        }

        return InvestmentHistoricalPortfolioSnapshot(
            date: date,
            marketValue: marketValue,
            remainingCostBasis: remainingCostBasis,
            realizedProfitLoss: realizedProfitLoss,
            unrealizedProfitLoss: unrealizedProfitLoss,
            totalFees: totalFees,
            openPositionCount: openPositionCount,
            transactionFallbackCount: transactionFallbackCount,
            unknownPriceCount: unknownPriceCount
        )
    }

    private static func makeIndex(
        transactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        asOf date: Date
    ) -> Index {
        var transactionsByHoldingID: [UUID: [InvestmentTransaction]] = [:]
        for transaction in transactions where transaction.date <= date {
            guard let holdingID = transaction.holding?.id else { continue }
            transactionsByHoldingID[holdingID, default: []].append(transaction)
        }
        for key in Array(transactionsByHoldingID.keys) {
            transactionsByHoldingID[key]?.sort(by: transactionChronologicalSort)
        }

        var snapshotsByHoldingID: [UUID: [HoldingPriceSnapshot]] = [:]
        for snapshot in priceSnapshots where snapshot.date <= date {
            guard let holdingID = snapshot.holding?.id else { continue }
            snapshotsByHoldingID[holdingID, default: []].append(snapshot)
        }
        for key in Array(snapshotsByHoldingID.keys) {
            snapshotsByHoldingID[key]?.sort(by: snapshotChronologicalSort)
        }

        return Index(
            transactionsByHoldingID: transactionsByHoldingID,
            snapshotsByHoldingID: snapshotsByHoldingID
        )
    }

    private static func startDate(
        for period: InvestmentHistoryPeriod,
        earliest: Date,
        endDate: Date,
        calendar: Calendar
    ) -> Date {
        switch period {
        case .oneMonth:
            return max(calendar.date(byAdding: .month, value: -1, to: endDate) ?? earliest, earliest)
        case .threeMonths:
            return max(calendar.date(byAdding: .month, value: -3, to: endDate) ?? earliest, earliest)
        case .oneYear:
            return max(calendar.date(byAdding: .year, value: -1, to: endDate) ?? earliest, earliest)
        case .all:
            return min(earliest, endDate)
        }
    }

    private static func sampleDates(
        period: InvestmentHistoryPeriod,
        startDate: Date,
        endDate: Date,
        calendar: Calendar
    ) -> [Date] {
        guard startDate < endDate else { return [endDate] }

        let component: Calendar.Component
        let step: Int
        switch period {
        case .oneMonth:
            component = .day
            step = 1
        case .threeMonths:
            component = .day
            step = 3
        case .oneYear:
            component = .day
            step = 14
        case .all:
            let monthSpan = calendar.dateComponents(
                [.month],
                from: calendar.startOfMonth(for: startDate),
                to: calendar.startOfMonth(for: endDate)
            ).month ?? 0
            component = .month
            step = monthSpan <= 36 ? 1 : 3
        }

        var result: [Date] = []
        var cursor = startDate
        while cursor < endDate {
            result.append(cursor)
            guard let next = calendar.date(byAdding: component, value: step, to: cursor), next > cursor else {
                break
            }
            cursor = next
        }
        if result.last != endDate {
            result.append(endDate)
        }
        return result
    }

    private static func snapshotObservationSort(
        _ lhs: HoldingPriceSnapshot,
        _ rhs: HoldingPriceSnapshot
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func transactionObservationSort(
        _ lhs: InvestmentTransaction,
        _ rhs: InvestmentTransaction
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func transactionChronologicalSort(
        _ lhs: InvestmentTransaction,
        _ rhs: InvestmentTransaction
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func snapshotChronologicalSort(
        _ lhs: HoldingPriceSnapshot,
        _ rhs: HoldingPriceSnapshot
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
