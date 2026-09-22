import Foundation

struct WealthSummary: Equatable {
    let positiveAccountBalances: Decimal
    let negativeAccountBalances: Decimal
    let manualAssetValue: Decimal
    let investmentValue: Decimal
    let manualLiabilityValue: Decimal

    var accountNetValue: Decimal {
        positiveAccountBalances - negativeAccountBalances
    }

    var grossAssets: Decimal {
        positiveAccountBalances + manualAssetValue + investmentValue
    }

    var totalLiabilities: Decimal {
        negativeAccountBalances + manualLiabilityValue
    }

    var netWorth: Decimal {
        grossAssets - totalLiabilities
    }

    var debtToAssetRatio: Double? {
        guard grossAssets > 0 else { return nil }
        return (totalLiabilities / grossAssets * 100).doubleValue
    }
}

enum WealthCalculator {
    /// Builds the current wealth summary from normal account balances, simple
    /// investment-account values and manually valued assets/liabilities.
    ///
    /// V2.0.1 keeps the legacy holding engine for backward compatibility. An
    /// investment account switches to the simple model as soon as it has a
    /// manual `BalanceSnapshot`, or immediately when it has no linked legacy
    /// holdings. Legacy holdings remain a fallback only until that switch.
    static func summary(
        accounts: [Account],
        transactions: [FinanceTransaction],
        assets: [Asset],
        liabilities: [Liability],
        holdings: [Holding] = [],
        investmentTransactions: [InvestmentTransaction] = [],
        balanceSnapshots: [BalanceSnapshot] = [],
        asOf date: Date = .now,
        includeArchivedAccounts: Bool = true,
        includeArchivedItems: Bool = false,
        calendar: Calendar = .current
    ) -> WealthSummary {
        let visibleAccounts = accounts.filter { includeArchivedAccounts || !$0.isArchived }
        let visibleAccountIDs = Set(visibleAccounts.map(\.id))

        let relevantHoldings = holdings.filter { holding in
            (includeArchivedItems || !holding.isArchived)
                && holding.isIncludedInNetWorth
                && holding.priceUpdatedAt <= date
        }

        let linkedLegacyAccountIDs: Set<UUID> = Set(
            relevantHoldings.compactMap { holding -> UUID? in
                guard let account = holding.account,
                      account.type == .investments else {
                    return nil
                }

                return account.id
            }
        )
        
        var simpleInvestmentAccountIDs = Set<UUID>()
        var legacyInvestmentAccountIDs = Set<UUID>()

        for account in visibleAccounts where account.type == .investments {
            let hasManualValue = FinanceCalculator.investmentAccountHasManualValue(
                account,
                snapshots: balanceSnapshots,
                upTo: date
            )
            if linkedLegacyAccountIDs.contains(account.id) && !hasManualValue {
                legacyInvestmentAccountIDs.insert(account.id)
            } else {
                simpleInvestmentAccountIDs.insert(account.id)
            }
        }

        var positiveAccountBalances: Decimal = 0
        var negativeAccountBalances: Decimal = 0
        var simpleInvestmentValue: Decimal = 0

        for account in visibleAccounts {
            let balance = FinanceCalculator.balance(
                for: account,
                transactions: transactions,
                investmentTransactions: investmentTransactions,
                snapshots: balanceSnapshots,
                upTo: date,
                calendar: calendar
            )

            if account.type == .investments && simpleInvestmentAccountIDs.contains(account.id) {
                if balance >= 0 {
                    simpleInvestmentValue += balance
                } else {
                    negativeAccountBalances += balance.magnitude
                }
            } else if balance >= 0 {
                positiveAccountBalances += balance
            } else {
                negativeAccountBalances += balance.magnitude
            }
        }

        let manualAssetValue = assets
            .filter { asset in
                (includeArchivedItems || !asset.isArchived)
                    && asset.isIncludedInNetWorth
                    && asset.valuationDate <= date
            }
            .reduce(Decimal.zero) { partial, asset in
                partial + asset.currentValue
            }

        let manualLiabilityValue = liabilities
            .filter { liability in
                (includeArchivedItems || !liability.isArchived)
                    && liability.isIncludedInNetWorth
                    && liability.balanceDate <= date
            }
            .reduce(Decimal.zero) { partial, liability in
                partial + liability.currentBalance
            }

        let hasSimpleInvestmentAccount = !simpleInvestmentAccountIDs.isEmpty
        let legacyHoldingValue = relevantHoldings.reduce(Decimal.zero) { partial, holding in
            let shouldInclude: Bool
            if let account = holding.account, account.type == .investments {
                shouldInclude = visibleAccountIDs.contains(account.id)
                    && legacyInvestmentAccountIDs.contains(account.id)
            } else {
                // Unlinked holdings are supported only as a legacy fallback.
                shouldInclude = !hasSimpleInvestmentAccount
            }

            guard shouldInclude,
                  let position = try? InvestmentCalculator.positionSummary(
                    for: holding,
                    transactions: investmentTransactions,
                    asOf: date
                  ) else {
                return partial
            }
            return partial + position.marketValue
        }

        return WealthSummary(
            positiveAccountBalances: positiveAccountBalances,
            negativeAccountBalances: negativeAccountBalances,
            manualAssetValue: manualAssetValue,
            investmentValue: simpleInvestmentValue + legacyHoldingValue,
            manualLiabilityValue: manualLiabilityValue
        )
    }
}
