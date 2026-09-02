import Foundation

struct HistoricalWealthSnapshot: Equatable {
    let date: Date
    let accountNetValue: Decimal
    let investmentValue: Decimal
    let manualAssetValue: Decimal
    let manualLiabilityValue: Decimal
    let investmentDataIsComplete: Bool

    var grossAssets: Decimal {
        accountNetValue + investmentValue + manualAssetValue
    }

    var netWorth: Decimal {
        accountNetValue + investmentValue + manualAssetValue - manualLiabilityValue
    }

    var isComplete: Bool { investmentDataIsComplete }
}

enum WealthHistory {
    static func snapshot(
        accounts: [Account],
        financeTransactions: [FinanceTransaction],
        assets: [Asset],
        liabilities: [Liability],
        holdings: [Holding],
        investmentTransactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        assetValueSnapshots: [AssetValueSnapshot],
        liabilityBalanceSnapshots: [LiabilityBalanceSnapshot],
        asOf date: Date,
        calendar: Calendar = .current
    ) -> HistoricalWealthSnapshot {
        let accountValue = FinanceCalculator.netWorth(
            accounts: accounts,
            transactions: financeTransactions,
            investmentTransactions: investmentTransactions,
            upTo: date,
            calendar: calendar
        )

        let portfolio = try? InvestmentHistory.portfolioSnapshot(
            holdings: holdings,
            transactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            asOf: date,
            includedOnly: true,
            calendar: calendar
        )

        let investmentValue: Decimal
        let investmentDataIsComplete: Bool
        if let portfolio {
            investmentDataIsComplete = portfolio.isComplete
            investmentValue = portfolio.isComplete ? portfolio.marketValue : 0
        } else {
            investmentDataIsComplete = false
            investmentValue = 0
        }

        let manualAssetValue = assets
            .filter(\.isIncludedInNetWorth)
            .reduce(Decimal.zero) { partial, asset in
                partial + resolvedAssetValue(
                    asset,
                    snapshots: assetValueSnapshots,
                    asOf: date
                )
            }

        let manualLiabilityValue = liabilities
            .filter(\.isIncludedInNetWorth)
            .reduce(Decimal.zero) { partial, liability in
                partial + resolvedLiabilityBalance(
                    liability,
                    snapshots: liabilityBalanceSnapshots,
                    asOf: date
                )
            }

        return HistoricalWealthSnapshot(
            date: date,
            accountNetValue: accountValue,
            investmentValue: investmentValue,
            manualAssetValue: manualAssetValue,
            manualLiabilityValue: manualLiabilityValue,
            investmentDataIsComplete: investmentDataIsComplete
        )
    }

    static func netWorth(
        accounts: [Account],
        financeTransactions: [FinanceTransaction],
        assets: [Asset],
        liabilities: [Liability],
        holdings: [Holding],
        investmentTransactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        assetValueSnapshots: [AssetValueSnapshot],
        liabilityBalanceSnapshots: [LiabilityBalanceSnapshot],
        asOf date: Date,
        calendar: Calendar = .current
    ) -> Decimal {
        snapshot(
            accounts: accounts,
            financeTransactions: financeTransactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            asOf: date,
            calendar: calendar
        ).netWorth
    }

    static func earliestRelevantDate(
        accounts: [Account],
        financeTransactions: [FinanceTransaction],
        holdings: [Holding],
        investmentTransactions: [InvestmentTransaction],
        priceSnapshots: [HoldingPriceSnapshot],
        assets: [Asset],
        liabilities: [Liability],
        assetValueSnapshots: [AssetValueSnapshot],
        liabilityBalanceSnapshots: [LiabilityBalanceSnapshot],
        fallback: Date = .now
    ) -> Date {
        let dates = accounts.map(\.createdAt)
            + financeTransactions.map(\.date)
            + holdings.map(\.createdAt)
            + investmentTransactions.map(\.date)
            + priceSnapshots.map(\.date)
            + assets.map(\.createdAt)
            + liabilities.map(\.createdAt)
            + assetValueSnapshots.map(\.date)
            + liabilityBalanceSnapshots.map(\.date)
        return dates.min() ?? fallback
    }

    private static func resolvedAssetValue(
        _ asset: Asset,
        snapshots: [AssetValueSnapshot],
        asOf date: Date
    ) -> Decimal {
        if let value = ManualWealthHistoryService.assetValue(
            for: asset,
            snapshots: snapshots,
            asOf: date
        ) {
            return value
        }

        guard asset.valuationDate <= date else { return 0 }
        if asset.isArchived && asset.updatedAt <= date { return 0 }
        return asset.currentValue
    }

    private static func resolvedLiabilityBalance(
        _ liability: Liability,
        snapshots: [LiabilityBalanceSnapshot],
        asOf date: Date
    ) -> Decimal {
        if let balance = ManualWealthHistoryService.liabilityBalance(
            for: liability,
            snapshots: snapshots,
            asOf: date
        ) {
            return balance
        }

        guard liability.balanceDate <= date else { return 0 }
        if liability.isArchived && liability.updatedAt <= date { return 0 }
        return liability.currentBalance
    }
}
