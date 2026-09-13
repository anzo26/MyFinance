import Foundation

struct InvestmentPositionSummary: Equatable {
    let quantity: Decimal
    let averageCostPerUnit: Decimal
    let remainingCostBasis: Decimal
    let marketValue: Decimal
    let realizedProfitLoss: Decimal
    let unrealizedProfitLoss: Decimal
    let totalFees: Decimal

    var unrealizedReturnPercentage: Double? {
        guard remainingCostBasis > 0 else { return nil }
        return (unrealizedProfitLoss / remainingCostBasis * 100).doubleValue
    }

    var totalProfitLoss: Decimal {
        realizedProfitLoss + unrealizedProfitLoss
    }

    var isClosed: Bool {
        quantity == 0
    }

    static let zero = InvestmentPositionSummary(
        quantity: 0,
        averageCostPerUnit: 0,
        remainingCostBasis: 0,
        marketValue: 0,
        realizedProfitLoss: 0,
        unrealizedProfitLoss: 0,
        totalFees: 0
    )
}

struct InvestmentPortfolioSummary: Equatable {
    let marketValue: Decimal
    let remainingCostBasis: Decimal
    let realizedProfitLoss: Decimal
    let unrealizedProfitLoss: Decimal
    let totalFees: Decimal

    var unrealizedReturnPercentage: Double? {
        guard remainingCostBasis > 0 else { return nil }
        return (unrealizedProfitLoss / remainingCostBasis * 100).doubleValue
    }

    var totalProfitLoss: Decimal {
        realizedProfitLoss + unrealizedProfitLoss
    }
}

enum InvestmentCalculationError: LocalizedError, Equatable {
    case invalidTransaction
    case missingHolding
    case oversoldPosition

    var errorDescription: String? {
        switch self {
        case .invalidTransaction:
            return "Investicijska transakcija vsebuje neveljavno količino, ceno ali strošek."
        case .missingHolding:
            return "Investicijska transakcija ni povezana s pozicijo."
        case .oversoldPosition:
            return "Prodana količina presega količino, ki je bila takrat na voljo."
        }
    }
}

enum InvestmentCalculator {
    /// Derives a unit price from a total position value. This is used by the
    /// simplified investment UX so users can enter the numbers they see at
    /// their broker instead of calculating prices per unit manually.
    static func unitPrice(totalValue: Decimal, quantity: Decimal) -> Decimal? {
        guard totalValue > 0, quantity > 0 else { return nil }
        return totalValue / quantity
    }

    /// Derives the execution price from the cash amount the user actually paid
    /// or received. For buys, `cashAmount` includes the fee. For sells, it is
    /// the net amount received after the fee.
    static func executionPrice(
        type: InvestmentTransactionType,
        cashAmount: Decimal,
        quantity: Decimal,
        fee: Decimal = 0
    ) -> Decimal? {
        guard cashAmount > 0, quantity > 0, fee >= 0 else { return nil }

        let grossAmount: Decimal
        switch type {
        case .buy:
            grossAmount = cashAmount - fee
        case .sell:
            grossAmount = cashAmount + fee
        }

        guard grossAmount > 0 else { return nil }
        return grossAmount / quantity
    }

    static func transactions(
        for holding: Holding,
        from transactions: [InvestmentTransaction]
    ) -> [InvestmentTransaction] {
        transactions
            .filter { $0.holding?.id == holding.id }
            .sorted(by: transactionSort)
    }

    static func positionSummary(
        for holding: Holding,
        transactions: [InvestmentTransaction],
        asOf date: Date = .now
    ) throws -> InvestmentPositionSummary {
        try positionSummary(
            currentPrice: holding.currentPrice,
            transactions: transactions.filter {
                $0.holding?.id == holding.id && $0.date <= date
            }
        )
    }

    static func positionSummary(
        currentPrice: Decimal,
        transactions: [InvestmentTransaction]
    ) throws -> InvestmentPositionSummary {
        var quantity: Decimal = 0
        var costBasis: Decimal = 0
        var realizedProfitLoss: Decimal = 0
        var totalFees: Decimal = 0

        for transaction in transactions.sorted(by: transactionSort) {
            guard transaction.quantity > 0,
                  transaction.pricePerUnit > 0,
                  transaction.fee >= 0 else {
                throw InvestmentCalculationError.invalidTransaction
            }
            if transaction.type == .sell,
               transaction.fee > transaction.quantity * transaction.pricePerUnit {
                throw InvestmentCalculationError.invalidTransaction
            }

            totalFees += transaction.fee

            switch transaction.type {
            case .buy:
                let purchaseCost = transaction.quantity * transaction.pricePerUnit + transaction.fee
                quantity += transaction.quantity
                costBasis += purchaseCost

            case .sell:
                guard transaction.quantity <= quantity else {
                    throw InvestmentCalculationError.oversoldPosition
                }

                let averageCost = quantity > 0 ? costBasis / quantity : 0
                let removedCostBasis = averageCost * transaction.quantity
                let proceeds = transaction.quantity * transaction.pricePerUnit - transaction.fee

                realizedProfitLoss += proceeds - removedCostBasis
                quantity -= transaction.quantity
                costBasis -= removedCostBasis

                if quantity == 0 {
                    costBasis = 0
                }
            }
        }

        let normalizedPrice = currentPrice.magnitude
        let averageCost = quantity > 0 ? costBasis / quantity : 0
        let marketValue = quantity * normalizedPrice
        let unrealizedProfitLoss = marketValue - costBasis

        return InvestmentPositionSummary(
            quantity: quantity,
            averageCostPerUnit: averageCost,
            remainingCostBasis: costBasis,
            marketValue: marketValue,
            realizedProfitLoss: realizedProfitLoss,
            unrealizedProfitLoss: unrealizedProfitLoss,
            totalFees: totalFees
        )
    }

    static func portfolioSummary(
        holdings: [Holding],
        transactions: [InvestmentTransaction],
        asOf date: Date = .now,
        includeArchived: Bool = false,
        includedOnly: Bool = false
    ) throws -> InvestmentPortfolioSummary {
        var marketValue: Decimal = 0
        var remainingCostBasis: Decimal = 0
        var realizedProfitLoss: Decimal = 0
        var unrealizedProfitLoss: Decimal = 0
        var totalFees: Decimal = 0

        for holding in holdings where (includeArchived || !holding.isArchived) && (!includedOnly || holding.isIncludedInNetWorth) {
            guard holding.priceUpdatedAt <= date else { continue }
            let summary = try positionSummary(
                for: holding,
                transactions: transactions,
                asOf: date
            )
            marketValue += summary.marketValue
            remainingCostBasis += summary.remainingCostBasis
            realizedProfitLoss += summary.realizedProfitLoss
            unrealizedProfitLoss += summary.unrealizedProfitLoss
            totalFees += summary.totalFees
        }

        return InvestmentPortfolioSummary(
            marketValue: marketValue,
            remainingCostBasis: remainingCostBasis,
            realizedProfitLoss: realizedProfitLoss,
            unrealizedProfitLoss: unrealizedProfitLoss,
            totalFees: totalFees
        )
    }

    static func validatesHistory(
        transactions: [InvestmentTransaction]
    ) -> Bool {
        do {
            _ = try positionSummary(currentPrice: 0, transactions: transactions)
            return true
        } catch {
            return false
        }
    }

    static func availableQuantity(
        for holding: Holding,
        transactions: [InvestmentTransaction],
        before transaction: InvestmentTransaction? = nil,
        onOrBefore date: Date = .now
    ) -> Decimal {
        let filtered = transactions.filter { candidate in
            guard candidate.holding?.id == holding.id,
                  candidate.id != transaction?.id else {
                return false
            }

            guard let transaction else {
                return candidate.date <= date
            }

            if candidate.date != date {
                return candidate.date < date
            }
            if candidate.createdAt != transaction.createdAt {
                return candidate.createdAt < transaction.createdAt
            }
            return candidate.id.uuidString < transaction.id.uuidString
        }
        return (try? positionSummary(currentPrice: 0, transactions: filtered).quantity) ?? 0
    }

    private static func transactionSort(
        _ lhs: InvestmentTransaction,
        _ rhs: InvestmentTransaction
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
