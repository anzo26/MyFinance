import Foundation

struct InvestmentPositionAnalytics: Identifiable, Equatable {
    enum Status: String, CaseIterable, Identifiable {
        case open
        case closed
        case archived

        var id: String { rawValue }
    }

    let id: UUID
    let status: Status
    let quantity: Decimal
    let marketValue: Decimal
    let remainingCostBasis: Decimal
    let realizedProfitLoss: Decimal
    let unrealizedProfitLoss: Decimal
    let totalProfitLoss: Decimal
    let totalFees: Decimal
    let lifetimePurchaseCost: Decimal
    let returnPercentage: Double?
    let portfolioWeightPercentage: Double
    let priceAgeDays: Int

    var isPriceStale: Bool {
        status == .open && priceAgeDays >= InvestmentAnalytics.stalePriceThresholdDays
    }
}

struct InvestmentTypeAllocation: Identifiable, Equatable {
    let type: HoldingType
    let marketValue: Decimal
    let weightPercentage: Double
    let positionCount: Int

    var id: String { type.rawValue }
}

struct InvestmentAnalyticsSnapshot: Equatable {
    let marketValue: Decimal
    let remainingCostBasis: Decimal
    let realizedProfitLoss: Decimal
    let unrealizedProfitLoss: Decimal
    let totalProfitLoss: Decimal
    let totalFees: Decimal
    let lifetimePurchaseCost: Decimal
    let totalReturnPercentage: Double?
    let openPositionCount: Int
    let closedPositionCount: Int
    let archivedPositionCount: Int
    let stalePriceCount: Int
    let topThreeWeightPercentage: Double
    let positions: [InvestmentPositionAnalytics]
    let typeAllocations: [InvestmentTypeAllocation]

    var largestPosition: InvestmentPositionAnalytics? {
        positions
            .filter { $0.status == .open && $0.marketValue > 0 }
            .max { $0.marketValue < $1.marketValue }
    }

    var bestOpenPosition: InvestmentPositionAnalytics? {
        positions
            .filter { $0.status == .open && $0.returnPercentage != nil }
            .max { ($0.returnPercentage ?? -.infinity) < ($1.returnPercentage ?? -.infinity) }
    }

    var worstOpenPosition: InvestmentPositionAnalytics? {
        positions
            .filter { $0.status == .open && $0.returnPercentage != nil }
            .min { ($0.returnPercentage ?? .infinity) < ($1.returnPercentage ?? .infinity) }
    }

    func position(id: UUID) -> InvestmentPositionAnalytics? {
        positions.first { $0.id == id }
    }
}

enum InvestmentAnalytics {
    static let stalePriceThresholdDays = 30

    static func snapshot(
        holdings: [Holding],
        transactions: [InvestmentTransaction],
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) throws -> InvestmentAnalyticsSnapshot {
        var transactionsByHoldingID: [UUID: [InvestmentTransaction]] = [:]
        for transaction in transactions where transaction.date <= date {
            guard let holdingID = transaction.holding?.id else { continue }
            transactionsByHoldingID[holdingID, default: []].append(transaction)
        }

        var preliminary: [InvestmentPositionAnalytics] = []
        preliminary.reserveCapacity(holdings.count)

        var marketValue: Decimal = 0
        var remainingCostBasis: Decimal = 0
        var realizedProfitLoss: Decimal = 0
        var unrealizedProfitLoss: Decimal = 0
        var totalFees: Decimal = 0
        var lifetimePurchaseCost: Decimal = 0
        var openPositionCount = 0
        var closedPositionCount = 0
        var archivedPositionCount = 0
        var stalePriceCount = 0

        for holding in holdings {
            guard holding.priceUpdatedAt <= date else { continue }

            let holdingTransactions = transactionsByHoldingID[holding.id] ?? []
            let summary = try InvestmentCalculator.positionSummary(
                currentPrice: holding.currentPrice,
                transactions: holdingTransactions
            )
            let purchaseCost = holdingTransactions.reduce(into: Decimal.zero) { result, transaction in
                if transaction.type == .buy {
                    result += transaction.quantity * transaction.pricePerUnit + transaction.fee
                }
            }

            marketValue += summary.marketValue
            remainingCostBasis += summary.remainingCostBasis
            realizedProfitLoss += summary.realizedProfitLoss
            unrealizedProfitLoss += summary.unrealizedProfitLoss
            totalFees += summary.totalFees
            lifetimePurchaseCost += purchaseCost

            let status: InvestmentPositionAnalytics.Status
            if holding.isArchived {
                status = .archived
                archivedPositionCount += 1
            } else if summary.quantity > 0 {
                status = .open
                openPositionCount += 1
            } else {
                status = .closed
                closedPositionCount += 1
            }

            let returnPercentage: Double?
            if purchaseCost > 0 {
                returnPercentage = (summary.totalProfitLoss / purchaseCost * 100).doubleValue
            } else {
                returnPercentage = nil
            }

            let start = calendar.startOfDay(for: holding.priceUpdatedAt)
            let end = calendar.startOfDay(for: date)
            let priceAgeDays = max(0, calendar.dateComponents([.day], from: start, to: end).day ?? 0)
            if status == .open, priceAgeDays >= stalePriceThresholdDays {
                stalePriceCount += 1
            }

            preliminary.append(
                InvestmentPositionAnalytics(
                    id: holding.id,
                    status: status,
                    quantity: summary.quantity,
                    marketValue: summary.marketValue,
                    remainingCostBasis: summary.remainingCostBasis,
                    realizedProfitLoss: summary.realizedProfitLoss,
                    unrealizedProfitLoss: summary.unrealizedProfitLoss,
                    totalProfitLoss: summary.totalProfitLoss,
                    totalFees: summary.totalFees,
                    lifetimePurchaseCost: purchaseCost,
                    returnPercentage: returnPercentage,
                    portfolioWeightPercentage: 0,
                    priceAgeDays: priceAgeDays
                )
            )
        }

        let activeMarketValue = preliminary
            .filter { $0.status == .open }
            .reduce(into: Decimal.zero) { $0 += $1.marketValue }

        let positions = preliminary.map { item in
            let weight: Double
            if item.status == .open, activeMarketValue > 0 {
                weight = (item.marketValue / activeMarketValue * 100).doubleValue
            } else {
                weight = 0
            }

            return InvestmentPositionAnalytics(
                id: item.id,
                status: item.status,
                quantity: item.quantity,
                marketValue: item.marketValue,
                remainingCostBasis: item.remainingCostBasis,
                realizedProfitLoss: item.realizedProfitLoss,
                unrealizedProfitLoss: item.unrealizedProfitLoss,
                totalProfitLoss: item.totalProfitLoss,
                totalFees: item.totalFees,
                lifetimePurchaseCost: item.lifetimePurchaseCost,
                returnPercentage: item.returnPercentage,
                portfolioWeightPercentage: weight,
                priceAgeDays: item.priceAgeDays
            )
        }

        let openPositions = positions
            .filter { $0.status == .open && $0.marketValue > 0 }
            .sorted { $0.marketValue > $1.marketValue }

        let topThreeWeightPercentage = openPositions
            .prefix(3)
            .reduce(0.0) { $0 + $1.portfolioWeightPercentage }

        let positionByID = Dictionary(uniqueKeysWithValues: positions.map { ($0.id, $0) })
        let typeAllocations = HoldingType.allCases.compactMap { type -> InvestmentTypeAllocation? in
            let matchingHoldings = holdings.filter { holding in
                guard holding.type == type,
                      let analytics = positionByID[holding.id] else {
                    return false
                }
                return analytics.status == .open && analytics.marketValue > 0
            }

            guard !matchingHoldings.isEmpty else { return nil }

            let value = matchingHoldings.reduce(into: Decimal.zero) { result, holding in
                result += positionByID[holding.id]?.marketValue ?? 0
            }
            let weight = activeMarketValue > 0
                ? (value / activeMarketValue * 100).doubleValue
                : 0

            return InvestmentTypeAllocation(
                type: type,
                marketValue: value,
                weightPercentage: weight,
                positionCount: matchingHoldings.count
            )
        }
        .sorted { lhs, rhs in
            if lhs.marketValue != rhs.marketValue { return lhs.marketValue > rhs.marketValue }
            return lhs.type.title.localizedStandardCompare(rhs.type.title) == .orderedAscending
        }

        let totalProfitLoss = realizedProfitLoss + unrealizedProfitLoss
        let totalReturnPercentage = lifetimePurchaseCost > 0
            ? (totalProfitLoss / lifetimePurchaseCost * 100).doubleValue
            : nil

        return InvestmentAnalyticsSnapshot(
            marketValue: marketValue,
            remainingCostBasis: remainingCostBasis,
            realizedProfitLoss: realizedProfitLoss,
            unrealizedProfitLoss: unrealizedProfitLoss,
            totalProfitLoss: totalProfitLoss,
            totalFees: totalFees,
            lifetimePurchaseCost: lifetimePurchaseCost,
            totalReturnPercentage: totalReturnPercentage,
            openPositionCount: openPositionCount,
            closedPositionCount: closedPositionCount,
            archivedPositionCount: archivedPositionCount,
            stalePriceCount: stalePriceCount,
            topThreeWeightPercentage: topThreeWeightPercentage,
            positions: positions,
            typeAllocations: typeAllocations
        )
    }
}
