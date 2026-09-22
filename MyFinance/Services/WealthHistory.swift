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
        balanceSnapshots: [BalanceSnapshot] = [],
        assetValueSnapshots: [AssetValueSnapshot],
        liabilityBalanceSnapshots: [LiabilityBalanceSnapshot],
        asOf date: Date,
        calendar: Calendar = .current
    ) -> HistoricalWealthSnapshot {
        let investmentAccounts = accounts.filter { $0.type == .investments }
        let linkedHoldingAccountIDs = Set<UUID>(
            holdings.compactMap { holding in
                guard holding.isIncludedInNetWorth,
                      let account = holding.account,
                      account.type == .investments else {
                    return nil
                }

                return account.id
            }
        )

        var simpleInvestmentAccountIDs = Set<UUID>()
        var legacyInvestmentAccountIDs = Set<UUID>()
        for account in investmentAccounts where account.createdAt <= date {
            let hasManualValue = FinanceCalculator.investmentAccountHasManualValue(
                account,
                snapshots: balanceSnapshots,
                upTo: date
            )
            if linkedHoldingAccountIDs.contains(account.id) && !hasManualValue {
                legacyInvestmentAccountIDs.insert(account.id)
            } else {
                simpleInvestmentAccountIDs.insert(account.id)
            }
        }

        let normalAndLegacyAccountValue = accounts
            .filter { !simpleInvestmentAccountIDs.contains($0.id) }
            .reduce(Decimal.zero) { partial, account in
                partial + FinanceCalculator.balance(
                    for: account,
                    transactions: financeTransactions,
                    investmentTransactions: investmentTransactions,
                    snapshots: balanceSnapshots,
                    upTo: date,
                    calendar: calendar
                )
            }

        let simpleInvestmentValue = accounts
            .filter { simpleInvestmentAccountIDs.contains($0.id) }
            .reduce(Decimal.zero) { partial, account in
                partial + FinanceCalculator.balance(
                    for: account,
                    transactions: financeTransactions,
                    investmentTransactions: investmentTransactions,
                    snapshots: balanceSnapshots,
                    upTo: date,
                    calendar: calendar
                )
            }

        let hasSimpleInvestmentAccount = !simpleInvestmentAccountIDs.isEmpty
        let legacyHoldings = holdings.filter { holding in
            guard holding.isIncludedInNetWorth else { return false }
            if let account = holding.account, account.type == .investments {
                return legacyInvestmentAccountIDs.contains(account.id)
            }
            return !hasSimpleInvestmentAccount
        }

        let legacyPortfolio: InvestmentHistoricalPortfolioSnapshot?
        if legacyHoldings.isEmpty {
            legacyPortfolio = nil
        } else {
            legacyPortfolio = try? InvestmentHistory.portfolioSnapshot(
                holdings: legacyHoldings,
                transactions: investmentTransactions,
                priceSnapshots: priceSnapshots,
                asOf: date,
                includedOnly: true,
                calendar: calendar
            )
        }

        let legacyInvestmentValue: Decimal
        let investmentDataIsComplete: Bool
        if legacyHoldings.isEmpty {
            legacyInvestmentValue = 0
            investmentDataIsComplete = true
        } else if let legacyPortfolio {
            investmentDataIsComplete = legacyPortfolio.isComplete
            legacyInvestmentValue = legacyPortfolio.isComplete ? legacyPortfolio.marketValue : 0
        } else {
            investmentDataIsComplete = false
            legacyInvestmentValue = 0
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
            accountNetValue: normalAndLegacyAccountValue,
            investmentValue: simpleInvestmentValue + legacyInvestmentValue,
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
        balanceSnapshots: [BalanceSnapshot] = [],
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
            balanceSnapshots: balanceSnapshots,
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
        balanceSnapshots: [BalanceSnapshot] = [],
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
            + balanceSnapshots.map(\.date)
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
