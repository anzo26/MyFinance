import Foundation
import XCTest
@testable import MyFinance

final class WealthHistoryTests: XCTestCase {
    func testFullNetWorthIncludesAccountsInvestmentsAssetsAndLiabilities() throws {
        let asOf = date(2026, 9, 2)
        let checking = Account(name: "TRR", type: .checking, openingBalance: 1_000, createdAt: date(2026, 1, 1))
        let asset = Asset(name: "Stanovanje", type: .realEstate, currentValue: 200_000, valuationDate: date(2026, 1, 1))
        let liability = Liability(name: "Kredit", type: .mortgage, currentBalance: 80_000, balanceDate: date(2026, 1, 1))
        let holding = Holding(name: "ETF", symbol: "ETF", type: .etf, currentPrice: 120, priceUpdatedAt: asOf)
        let buy = InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 100, date: date(2026, 1, 10), holding: holding)
        let price = HoldingPriceSnapshot(price: 120, date: asOf, holding: holding)
        let assetSnapshot = AssetValueSnapshot(value: 200_000, date: date(2026, 1, 1), source: .baseline, asset: asset)
        let liabilitySnapshot = LiabilityBalanceSnapshot(balance: 80_000, date: date(2026, 1, 1), source: .baseline, liability: liability)

        let result = WealthHistory.snapshot(
            accounts: [checking],
            financeTransactions: [],
            assets: [asset],
            liabilities: [liability],
            holdings: [holding],
            investmentTransactions: [buy],
            priceSnapshots: [price],
            assetValueSnapshots: [assetSnapshot],
            liabilityBalanceSnapshots: [liabilitySnapshot],
            asOf: asOf,
            calendar: utcCalendar
        )

        XCTAssertEqual(result.accountNetValue, 1_000)
        XCTAssertEqual(result.investmentValue, 1_200)
        XCTAssertEqual(result.manualAssetValue, 200_000)
        XCTAssertEqual(result.manualLiabilityValue, 80_000)
        XCTAssertEqual(result.netWorth, 122_200)
        XCTAssertTrue(result.isComplete)
    }

    func testHistoricalNetWorthUsesLastKnownManualValues() {
        let asset = Asset(name: "Stanovanje", type: .realEstate, currentValue: 220_000)
        let liability = Liability(name: "Kredit", type: .mortgage, currentBalance: 70_000)
        let assetSnapshots = [
            AssetValueSnapshot(value: 180_000, date: date(2025, 1, 1), asset: asset),
            AssetValueSnapshot(value: 210_000, date: date(2026, 1, 1), asset: asset)
        ]
        let liabilitySnapshots = [
            LiabilityBalanceSnapshot(balance: 100_000, date: date(2025, 1, 1), liability: liability),
            LiabilityBalanceSnapshot(balance: 80_000, date: date(2026, 1, 1), liability: liability)
        ]

        let old = WealthHistory.snapshot(
            accounts: [], financeTransactions: [], assets: [asset], liabilities: [liability],
            holdings: [], investmentTransactions: [], priceSnapshots: [],
            assetValueSnapshots: assetSnapshots, liabilityBalanceSnapshots: liabilitySnapshots,
            asOf: date(2025, 6, 1), calendar: utcCalendar
        )
        let newer = WealthHistory.snapshot(
            accounts: [], financeTransactions: [], assets: [asset], liabilities: [liability],
            holdings: [], investmentTransactions: [], priceSnapshots: [],
            assetValueSnapshots: assetSnapshots, liabilityBalanceSnapshots: liabilitySnapshots,
            asOf: date(2026, 6, 1), calendar: utcCalendar
        )

        XCTAssertEqual(old.netWorth, 80_000)
        XCTAssertEqual(newer.netWorth, 130_000)
    }

    func testArchivedAssetStopsContributingAfterArchiveEvent() {
        let asset = Asset(name: "Vozilo", type: .vehicle, currentValue: 20_000)
        let snapshots = [
            AssetValueSnapshot(value: 20_000, date: date(2026, 1, 1), source: .baseline, asset: asset),
            AssetValueSnapshot(value: 0, date: date(2026, 5, 1), source: .archived, asset: asset)
        ]

        let before = WealthHistory.netWorth(
            accounts: [], financeTransactions: [], assets: [asset], liabilities: [], holdings: [],
            investmentTransactions: [], priceSnapshots: [], assetValueSnapshots: snapshots,
            liabilityBalanceSnapshots: [], asOf: date(2026, 4, 1), calendar: utcCalendar
        )
        let after = WealthHistory.netWorth(
            accounts: [], financeTransactions: [], assets: [asset], liabilities: [], holdings: [],
            investmentTransactions: [], priceSnapshots: [], assetValueSnapshots: snapshots,
            liabilityBalanceSnapshots: [], asOf: date(2026, 6, 1), calendar: utcCalendar
        )

        XCTAssertEqual(before, 20_000)
        XCTAssertEqual(after, 0)
    }

    func testExcludedManualItemsAreExcludedAcrossHistory() {
        let asset = Asset(name: "Zbirka", type: .valuables, currentValue: 10_000, isIncludedInNetWorth: false)
        let liability = Liability(name: "Zasebni dolg", type: .other, currentBalance: 5_000, isIncludedInNetWorth: false)
        let result = WealthHistory.netWorth(
            accounts: [], financeTransactions: [], assets: [asset], liabilities: [liability], holdings: [],
            investmentTransactions: [], priceSnapshots: [],
            assetValueSnapshots: [AssetValueSnapshot(value: 10_000, date: date(2026, 1, 1), asset: asset)],
            liabilityBalanceSnapshots: [LiabilityBalanceSnapshot(balance: 5_000, date: date(2026, 1, 1), liability: liability)],
            asOf: date(2026, 9, 2), calendar: utcCalendar
        )
        XCTAssertEqual(result, 0)
    }

    func testSettledInvestmentDoesNotDoubleCountBrokerCash() throws {
        let broker = Account(name: "Broker", type: .investments, openingBalance: 1_000, createdAt: date(2026, 1, 1))
        let holding = Holding(name: "ETF", symbol: "ETF", type: .etf, currentPrice: 95, priceUpdatedAt: date(2026, 2, 1), account: broker)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 90,
            fee: 5,
            date: date(2026, 1, 15),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )
        let price = HoldingPriceSnapshot(price: 95, date: date(2026, 2, 1), holding: holding)

        let result = WealthHistory.snapshot(
            accounts: [broker], financeTransactions: [], assets: [], liabilities: [], holdings: [holding],
            investmentTransactions: [buy], priceSnapshots: [price], assetValueSnapshots: [],
            liabilityBalanceSnapshots: [], asOf: date(2026, 2, 1), calendar: utcCalendar
        )

        XCTAssertEqual(result.accountNetValue, 95)
        XCTAssertEqual(result.investmentValue, 950)
        XCTAssertEqual(result.netWorth, 1_045)
    }

    func testSimpleInvestmentAccountSnapshotFeedsHistoricalNetWorth() {
        let checking = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let investments = Account(
            name: "Investicije",
            type: .investments,
            openingBalance: 500,
            createdAt: date(2026, 1, 1)
        )
        let transfer = FinanceTransaction(
            type: .transfer,
            amount: 100,
            date: date(2026, 1, 10),
            account: checking,
            transferAccount: investments
        )
        let manualValue = BalanceSnapshot(
            account: investments,
            date: date(2026, 2, 1),
            balance: 650
        )

        let before = WealthHistory.snapshot(
            accounts: [checking, investments],
            financeTransactions: [transfer],
            assets: [],
            liabilities: [],
            holdings: [],
            investmentTransactions: [],
            priceSnapshots: [],
            balanceSnapshots: [manualValue],
            assetValueSnapshots: [],
            liabilityBalanceSnapshots: [],
            asOf: date(2026, 1, 20),
            calendar: utcCalendar
        )
        let after = WealthHistory.snapshot(
            accounts: [checking, investments],
            financeTransactions: [transfer],
            assets: [],
            liabilities: [],
            holdings: [],
            investmentTransactions: [],
            priceSnapshots: [],
            balanceSnapshots: [manualValue],
            assetValueSnapshots: [],
            liabilityBalanceSnapshots: [],
            asOf: date(2026, 2, 2),
            calendar: utcCalendar
        )

        XCTAssertEqual(before.accountNetValue, 900)
        XCTAssertEqual(before.investmentValue, 600)
        XCTAssertEqual(before.netWorth, 1_500)

        XCTAssertEqual(after.accountNetValue, 900)
        XCTAssertEqual(after.investmentValue, 650)
        XCTAssertEqual(after.netWorth, 1_550)
        XCTAssertTrue(after.isComplete)
    }

    func testEarliestRelevantDateIncludesManualWealthHistory() {
        let asset = Asset(name: "Stanovanje", type: .realEstate, currentValue: 200_000, createdAt: date(2025, 1, 1))
        let snapshot = AssetValueSnapshot(value: 150_000, date: date(2020, 1, 1), asset: asset)

        let earliest = WealthHistory.earliestRelevantDate(
            accounts: [], financeTransactions: [], holdings: [], investmentTransactions: [], priceSnapshots: [],
            assets: [asset], liabilities: [], assetValueSnapshots: [snapshot], liabilityBalanceSnapshots: [],
            fallback: date(2026, 9, 2)
        )

        XCTAssertEqual(earliest, date(2020, 1, 1))
    }

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.calendar = utcCalendar
        components.timeZone = utcCalendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        return components.date!
    }
}
