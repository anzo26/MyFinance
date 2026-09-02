import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class InvestmentHistoryBackupTests: XCTestCase {
    func testVersionEightRoundTripsPriceHistory() throws {
        let holding = Holding(
            name: "Vanguard FTSE All-World",
            symbol: "VWCE",
            type: .etf,
            currentPrice: 125,
            priceUpdatedAt: date(2026, 8, 1)
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            date: date(2026, 1, 1),
            holding: holding
        )
        let firstPrice = HoldingPriceSnapshot(
            price: 110,
            date: date(2026, 4, 1),
            source: .manual,
            holding: holding
        )
        let latestPrice = HoldingPriceSnapshot(
            price: 125,
            date: date(2026, 8, 1),
            source: .manual,
            holding: holding
        )

        let data = try BackupService.makePayloadData(
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            holdings: [holding],
            investmentTransactions: [buy],
            holdingPriceSnapshots: [firstPrice, latestPrice],
            baseCurrency: "EUR"
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 9)
        XCTAssertEqual(payload.holdingPriceSnapshots?.count, 2)

        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        try BackupService.restore(payload: payload, context: context)

        let restoredHoldings = try context.fetch(FetchDescriptor<Holding>())
        let restoredSnapshots = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        let restoredHolding = try XCTUnwrap(restoredHoldings.first)

        XCTAssertEqual(restoredSnapshots.count, 2)
        XCTAssertEqual(Set(restoredSnapshots.compactMap { $0.holding?.id }), Set([restoredHolding.id]))
        XCTAssertEqual(restoredHolding.currentPrice, 125)
        XCTAssertEqual(restoredHolding.priceUpdatedAt, date(2026, 8, 1))
    }

    func testVersionEightSynthesizesBaselineIfCallerHasNoPriceSnapshots() throws {
        let holding = Holding(
            name: "Legacy-like holding",
            type: .stock,
            currentPrice: 90,
            priceUpdatedAt: date(2026, 7, 1)
        )

        let data = try BackupService.makePayloadData(
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            holdings: [holding],
            investmentTransactions: [],
            holdingPriceSnapshots: [],
            baseCurrency: "EUR"
        )
        let payload = try BackupService.decodePayloadData(data)
        let snapshot = try XCTUnwrap(payload.holdingPriceSnapshots?.first)

        XCTAssertEqual(snapshot.holdingID, holding.id)
        XCTAssertEqual(snapshot.price, 90)
        XCTAssertEqual(snapshot.date, date(2026, 7, 1))
        XCTAssertEqual(snapshot.sourceRawValue, HoldingPriceSnapshotSource.baseline.rawValue)
    }

    func testVersionSevenRestoreCreatesBaselinePriceHistory() throws {
        let holdingID = UUID()
        let payload = BackupPayload(
            version: 7,
            exportedAt: date(2026, 9, 2),
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [],
            liabilities: [],
            holdings: [
                BackupHolding(
                    id: holdingID,
                    name: "ETF",
                    symbol: "ETF",
                    typeRawValue: HoldingType.etf.rawValue,
                    currentPrice: 123,
                    priceUpdatedAt: date(2026, 8, 10),
                    currencyCode: "EUR",
                    accountID: nil,
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: date(2026, 1, 1),
                    updatedAt: date(2026, 8, 10)
                )
            ],
            investmentTransactions: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        try BackupService.restore(payload: payload, context: context)

        let restored = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        XCTAssertEqual(restored.count, 1)
        XCTAssertEqual(restored.first?.holding?.id, holdingID)
        XCTAssertEqual(restored.first?.price, 123)
        XCTAssertEqual(restored.first?.date, date(2026, 8, 10))
        XCTAssertEqual(restored.first?.source, .baseline)
    }

    func testVersionEightRejectsPriceSnapshotForUnknownHolding() {
        let payload = BackupPayload(
            version: 8,
            exportedAt: date(2026, 9, 2),
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [],
            liabilities: [],
            holdings: [],
            investmentTransactions: [],
            holdingPriceSnapshots: [
                BackupHoldingPriceSnapshot(
                    id: UUID(),
                    price: 100,
                    date: date(2026, 8, 1),
                    sourceRawValue: HoldingPriceSnapshotSource.manual.rawValue,
                    holdingID: UUID(),
                    createdAt: date(2026, 8, 1),
                    updatedAt: date(2026, 8, 1)
                )
            ],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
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
