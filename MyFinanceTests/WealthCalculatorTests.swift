import XCTest
@testable import MyFinance

final class WealthCalculatorTests: XCTestCase {
    func testSummaryAddsAssetsAndSubtractsAllLiabilities() {
        let checking = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let savings = Account(
            name: "Varčevanje",
            type: .savings,
            openingBalance: 500,
            createdAt: date(2026, 1, 1)
        )
        let overdrawn = Account(
            name: "Prekoračitev",
            type: .checking,
            openingBalance: -100,
            createdAt: date(2026, 1, 1)
        )
        let expense = FinanceTransaction(
            type: .expense,
            amount: 200,
            date: date(2026, 2, 1),
            account: checking
        )
        let property = Asset(
            name: "Stanovanje",
            type: .realEstate,
            currentValue: 10_000,
            valuationDate: date(2026, 2, 1)
        )
        let mortgage = Liability(
            name: "Kredit",
            type: .mortgage,
            currentBalance: 4_000,
            balanceDate: date(2026, 2, 1)
        )

        let result = WealthCalculator.summary(
            accounts: [checking, savings, overdrawn],
            transactions: [expense],
            assets: [property],
            liabilities: [mortgage],
            asOf: date(2026, 3, 1),
            calendar: calendar
        )

        XCTAssertEqual(result.positiveAccountBalances, 1_300)
        XCTAssertEqual(result.negativeAccountBalances, 100)
        XCTAssertEqual(result.manualAssetValue, 10_000)
        XCTAssertEqual(result.manualLiabilityValue, 4_000)
        XCTAssertEqual(result.grossAssets, 11_300)
        XCTAssertEqual(result.totalLiabilities, 4_100)
        XCTAssertEqual(result.netWorth, 7_200)
    }

    func testTransferDoesNotChangeNetWorth() {
        let checking = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let savings = Account(
            name: "Varčevanje",
            type: .savings,
            openingBalance: 500,
            createdAt: date(2026, 1, 1)
        )
        let transfer = FinanceTransaction(
            type: .transfer,
            amount: 300,
            date: date(2026, 2, 1),
            account: checking,
            transferAccount: savings
        )

        let result = WealthCalculator.summary(
            accounts: [checking, savings],
            transactions: [transfer],
            assets: [],
            liabilities: [],
            asOf: date(2026, 3, 1),
            calendar: calendar
        )

        XCTAssertEqual(result.accountNetValue, 1_500)
        XCTAssertEqual(result.netWorth, 1_500)
    }

    func testSummaryExcludesArchivedAndOptedOutItemsByDefault() {
        let activeAsset = Asset(
            name: "Aktivno",
            type: .other,
            currentValue: 1_000,
            valuationDate: date(2026, 1, 1)
        )
        let archivedAsset = Asset(
            name: "Arhivirano",
            type: .other,
            currentValue: 2_000,
            valuationDate: date(2026, 1, 1),
            isArchived: true
        )
        let excludedAsset = Asset(
            name: "Ne vštevaj",
            type: .other,
            currentValue: 3_000,
            valuationDate: date(2026, 1, 1),
            isIncludedInNetWorth: false
        )
        let activeLiability = Liability(
            name: "Aktivna obveznost",
            type: .other,
            currentBalance: 200,
            balanceDate: date(2026, 1, 1)
        )
        let archivedLiability = Liability(
            name: "Arhivirana obveznost",
            type: .other,
            currentBalance: 400,
            balanceDate: date(2026, 1, 1),
            isArchived: true
        )

        let result = WealthCalculator.summary(
            accounts: [],
            transactions: [],
            assets: [activeAsset, archivedAsset, excludedAsset],
            liabilities: [activeLiability, archivedLiability],
            asOf: date(2026, 2, 1),
            calendar: calendar
        )

        XCTAssertEqual(result.manualAssetValue, 1_000)
        XCTAssertEqual(result.manualLiabilityValue, 200)
        XCTAssertEqual(result.netWorth, 800)
    }

    func testFutureValuationsDoNotAffectEarlierSummary() {
        let asset = Asset(
            name: "Prihodnja cenitev",
            type: .realEstate,
            currentValue: 100_000,
            valuationDate: date(2026, 6, 1)
        )
        let liability = Liability(
            name: "Prihodnje stanje",
            type: .mortgage,
            currentBalance: 50_000,
            balanceDate: date(2026, 6, 1)
        )

        let result = WealthCalculator.summary(
            accounts: [],
            transactions: [],
            assets: [asset],
            liabilities: [liability],
            asOf: date(2026, 5, 31),
            calendar: calendar
        )

        XCTAssertEqual(result.manualAssetValue, 0)
        XCTAssertEqual(result.manualLiabilityValue, 0)
        XCTAssertEqual(result.netWorth, 0)
    }

    func testArchivedAccountsRemainIncludedByDefaultAndCanBeExcluded() {
        let archivedAccount = Account(
            name: "Closed savings",
            type: .savings,
            openingBalance: 500,
            createdAt: date(2026, 1, 1),
            isArchived: true
        )

        let defaultResult = WealthCalculator.summary(
            accounts: [archivedAccount],
            transactions: [],
            assets: [],
            liabilities: [],
            asOf: date(2026, 2, 1),
            calendar: calendar
        )
        let activeOnlyResult = WealthCalculator.summary(
            accounts: [archivedAccount],
            transactions: [],
            assets: [],
            liabilities: [],
            asOf: date(2026, 2, 1),
            includeArchivedAccounts: false,
            calendar: calendar
        )

        XCTAssertEqual(defaultResult.netWorth, 500)
        XCTAssertEqual(activeOnlyResult.netWorth, 0)
    }

    func testModelsNormalizeNegativeAmountsAndCurrencyCodes() {
        let asset = Asset(
            name: "  Vozilo  ",
            type: .vehicle,
            currentValue: -12_500,
            purchaseValue: -18_000,
            currencyCode: " eur ",
            note: "  Opomba  "
        )
        let liability = Liability(
            name: "  Kredit  ",
            type: .vehicleLoan,
            currentBalance: -7_500,
            originalAmount: -10_000,
            interestRate: -4.5,
            monthlyPayment: -250,
            currencyCode: " eur "
        )

        XCTAssertEqual(asset.name, "Vozilo")
        XCTAssertEqual(asset.currentValue, 12_500)
        XCTAssertEqual(asset.purchaseValue, 18_000)
        XCTAssertEqual(asset.currencyCode, "EUR")
        XCTAssertEqual(asset.note, "Opomba")

        XCTAssertEqual(liability.name, "Kredit")
        XCTAssertEqual(liability.currentBalance, 7_500)
        XCTAssertEqual(liability.originalAmount, 10_000)
        XCTAssertEqual(liability.interestRate, 4.5)
        XCTAssertEqual(liability.monthlyPayment, 250)
        XCTAssertEqual(liability.currencyCode, "EUR")
    }

    func testSettledInvestmentPurchaseMovesCashIntoHoldingAndOnlyFeeReducesNetWorth() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let holding = Holding(
            name: "ETF",
            type: .etf,
            currentPrice: 90,
            priceUpdatedAt: date(2026, 1, 10),
            account: broker
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 90,
            fee: 5,
            date: date(2026, 1, 10),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )

        let result = WealthCalculator.summary(
            accounts: [broker],
            transactions: [],
            assets: [],
            liabilities: [],
            holdings: [holding],
            investmentTransactions: [buy],
            asOf: date(2026, 1, 11),
            calendar: calendar
        )

        XCTAssertEqual(result.positiveAccountBalances, 95)
        XCTAssertEqual(result.investmentValue, 900)
        XCTAssertEqual(result.netWorth, 995)
    }

    func testSimpleInvestmentAccountIsClassifiedAsInvestmentValue() {
        let investments = Account(
            name: "Investicije",
            type: .investments,
            openingBalance: 1_250,
            createdAt: date(2026, 1, 1)
        )

        let result = WealthCalculator.summary(
            accounts: [investments],
            transactions: [],
            assets: [],
            liabilities: [],
            asOf: date(2026, 2, 1),
            calendar: calendar
        )

        XCTAssertEqual(result.positiveAccountBalances, 0)
        XCTAssertEqual(result.investmentValue, 1_250)
        XCTAssertEqual(result.netWorth, 1_250)
    }

    func testManualInvestmentValueSwitchesLegacyBrokerToSimpleModeWithoutDoubleCounting() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let holding = Holding(
            name: "ETF",
            type: .etf,
            currentPrice: 100,
            priceUpdatedAt: date(2026, 2, 1),
            account: broker
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 5,
            pricePerUnit: 100,
            date: date(2026, 1, 10),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )
        let manualValue = BalanceSnapshot(
            account: broker,
            date: date(2026, 2, 1),
            balance: 1_100
        )

        let result = WealthCalculator.summary(
            accounts: [broker],
            transactions: [],
            assets: [],
            liabilities: [],
            holdings: [holding],
            investmentTransactions: [buy],
            balanceSnapshots: [manualValue],
            asOf: date(2026, 2, 2),
            calendar: calendar
        )

        XCTAssertEqual(result.positiveAccountBalances, 0)
        XCTAssertEqual(result.investmentValue, 1_100)
        XCTAssertEqual(result.netWorth, 1_100)
    }

    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(
            from: DateComponents(
                timeZone: calendar.timeZone,
                year: year,
                month: month,
                day: day
            )
        )!
    }
}
