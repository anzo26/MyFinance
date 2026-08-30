import Foundation

struct WealthSummary: Equatable {
    let positiveAccountBalances: Decimal
    let negativeAccountBalances: Decimal
    let manualAssetValue: Decimal
    let manualLiabilityValue: Decimal

    var accountNetValue: Decimal {
        positiveAccountBalances - negativeAccountBalances
    }

    var grossAssets: Decimal {
        positiveAccountBalances + manualAssetValue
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
    /// Builds the current wealth summary from account balances and manually
    /// valued assets/liabilities.
    ///
    /// All included values are expected to use the app's base currency. FX
    /// conversion remains outside this milestone.
    static func summary(
        accounts: [Account],
        transactions: [FinanceTransaction],
        assets: [Asset],
        liabilities: [Liability],
        asOf date: Date = .now,
        includeArchivedAccounts: Bool = true,
        includeArchivedItems: Bool = false,
        calendar: Calendar = .current
    ) -> WealthSummary {
        var positiveAccountBalances: Decimal = 0
        var negativeAccountBalances: Decimal = 0

        for account in accounts where includeArchivedAccounts || !account.isArchived {
            let balance = FinanceCalculator.balance(
                for: account,
                transactions: transactions,
                upTo: date,
                calendar: calendar
            )

            if balance >= 0 {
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

        return WealthSummary(
            positiveAccountBalances: positiveAccountBalances,
            negativeAccountBalances: negativeAccountBalances,
            manualAssetValue: manualAssetValue,
            manualLiabilityValue: manualLiabilityValue
        )
    }
}
