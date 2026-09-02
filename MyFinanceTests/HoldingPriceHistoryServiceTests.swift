import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class HoldingPriceHistoryServiceTests: XCTestCase {
    func testUpsertCreatesSnapshotAndSynchronizesCurrentPrice() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100, priceUpdatedAt: date(2026, 1, 1))
        context.insert(holding)

        let snapshot = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 120,
            date: date(2026, 2, 10, hour: 15),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )
        try context.save()

        XCTAssertEqual(snapshot.price, 120)
        XCTAssertEqual(snapshot.date, date(2026, 2, 10))
        XCTAssertEqual(holding.currentPrice, 120)
        XCTAssertEqual(holding.priceUpdatedAt, date(2026, 2, 10))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HoldingPriceSnapshot>()), 1)
    }

    func testBackfilledOlderPriceDoesNotOverwriteNewerCurrentPrice() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100)
        context.insert(holding)

        _ = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 130,
            date: date(2026, 8, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )
        _ = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 110,
            date: date(2026, 4, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(holding.currentPrice, 130)
        XCTAssertEqual(holding.priceUpdatedAt, date(2026, 8, 1))
    }

    func testSecondUpsertOnSameDayUpdatesExistingSnapshot() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100)
        context.insert(holding)

        let first = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 120,
            date: date(2026, 6, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )
        let second = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 125,
            date: date(2026, 6, 1, hour: 18),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(first.id, second.id)
        XCTAssertEqual(second.price, 125)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HoldingPriceSnapshot>()), 1)
    }

    func testDeletingLatestSnapshotFallsBackToPreviousPrice() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100)
        context.insert(holding)

        let older = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 110,
            date: date(2026, 5, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )
        let latest = try HoldingPriceHistoryService.upsertPrice(
            for: holding,
            price: 130,
            date: date(2026, 8, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )

        try HoldingPriceHistoryService.delete(latest, context: context, now: date(2026, 9, 2))

        XCTAssertEqual(holding.currentPrice, older.price)
        XCTAssertEqual(holding.priceUpdatedAt, older.date)
    }

    func testDeletingOnlySnapshotIsRejected() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100)
        let snapshot = HoldingPriceSnapshot(price: 100, date: date(2026, 1, 1), holding: holding)
        context.insert(holding)
        context.insert(snapshot)
        try context.save()

        XCTAssertThrowsError(
            try HoldingPriceHistoryService.delete(snapshot, context: context)
        ) { error in
            XCTAssertEqual(error as? HoldingPriceHistoryError, .lastSnapshotCannotBeDeleted)
        }
    }

    func testBootstrapCreatesExactlyOneBaselinePerLegacyHolding() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(
            name: "Legacy ETF",
            type: .etf,
            currentPrice: 140,
            priceUpdatedAt: date(2026, 8, 1)
        )
        context.insert(holding)
        try context.save()

        HoldingPriceHistoryService.bootstrapIfNeeded(
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )
        HoldingPriceHistoryService.bootstrapIfNeeded(
            context: context,
            now: date(2026, 9, 2),
            calendar: calendar
        )

        let snapshots = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        XCTAssertEqual(snapshots.count, 1)
        XCTAssertEqual(snapshots.first?.holding?.id, holding.id)
        XCTAssertEqual(snapshots.first?.price, 140)
        XCTAssertEqual(snapshots.first?.source, .baseline)
    }

    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        calendar.date(
            from: DateComponents(
                timeZone: calendar.timeZone,
                year: year,
                month: month,
                day: day,
                hour: hour
            )
        )!
    }
}
