import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class ManualWealthHistoryServiceTests: XCTestCase {
    func testBootstrapCreatesBaselineForExistingAssetAndLiability() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let asset = Asset(
            name: "Stanovanje",
            type: .realEstate,
            currentValue: 200_000,
            valuationDate: date(2026, 1, 15)
        )
        let liability = Liability(
            name: "Kredit",
            type: .mortgage,
            currentBalance: 80_000,
            balanceDate: date(2026, 1, 20)
        )
        context.insert(asset)
        context.insert(liability)
        try context.save()

        ManualWealthHistoryService.bootstrapIfNeeded(
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )

        let assetSnapshots = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
        let liabilitySnapshots = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        XCTAssertEqual(assetSnapshots.count, 1)
        XCTAssertEqual(assetSnapshots.first?.value, 200_000)
        XCTAssertEqual(assetSnapshots.first?.source, .baseline)
        XCTAssertEqual(assetSnapshots.first?.asset?.id, asset.id)
        XCTAssertEqual(liabilitySnapshots.count, 1)
        XCTAssertEqual(liabilitySnapshots.first?.balance, 80_000)
        XCTAssertEqual(liabilitySnapshots.first?.source, .baseline)
        XCTAssertEqual(liabilitySnapshots.first?.liability?.id, liability.id)
    }

    func testOlderAssetValuationDoesNotReplaceNewerCurrentValue() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let asset = Asset(
            name: "Stanovanje",
            type: .realEstate,
            currentValue: 220_000,
            valuationDate: date(2026, 8, 1)
        )
        context.insert(asset)
        try context.save()
        ManualWealthHistoryService.bootstrapIfNeeded(context: context, now: date(2026, 9, 2), calendar: utcCalendar)

        try ManualWealthHistoryService.upsertAssetValue(
            for: asset,
            value: 180_000,
            date: date(2025, 1, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )

        XCTAssertEqual(asset.currentValue, 220_000)
        XCTAssertEqual(asset.valuationDate, date(2026, 8, 1))
    }

    func testNewLiabilityBalanceSynchronizesCurrentBalance() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let liability = Liability(
            name: "Kredit",
            type: .mortgage,
            currentBalance: 100_000,
            balanceDate: date(2026, 1, 1)
        )
        context.insert(liability)
        try context.save()
        ManualWealthHistoryService.bootstrapIfNeeded(context: context, now: date(2026, 9, 2), calendar: utcCalendar)

        try ManualWealthHistoryService.upsertLiabilityBalance(
            for: liability,
            balance: 92_000,
            date: date(2026, 8, 31),
            note: "Po obroku",
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )

        XCTAssertEqual(liability.currentBalance, 92_000)
        XCTAssertEqual(liability.balanceDate, date(2026, 8, 31))
    }

    func testArchiveAndReactivateCreateHistoricalZeroAndResumeValue() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let asset = Asset(
            name: "Vozilo",
            type: .vehicle,
            currentValue: 20_000,
            valuationDate: date(2026, 1, 1)
        )
        context.insert(asset)
        try context.save()
        ManualWealthHistoryService.bootstrapIfNeeded(context: context, now: date(2026, 9, 2), calendar: utcCalendar)

        try ManualWealthHistoryService.recordArchiveState(
            archived: true,
            for: asset,
            context: context,
            now: date(2026, 5, 1, hour: 12)
        )
        try ManualWealthHistoryService.recordArchiveState(
            archived: false,
            for: asset,
            context: context,
            now: date(2026, 6, 1, hour: 12)
        )

        let snapshots = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
        XCTAssertEqual(
            ManualWealthHistoryService.assetValue(
                for: asset,
                snapshots: snapshots,
                asOf: date(2026, 5, 15)
            ),
            0
        )
        XCTAssertEqual(
            ManualWealthHistoryService.assetValue(
                for: asset,
                snapshots: snapshots,
                asOf: date(2026, 6, 15)
            ),
            20_000
        )
        XCTAssertFalse(asset.isArchived)
    }

    func testSameDayManualValuationUpdatesExistingRecord() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let asset = Asset(name: "Posel", type: .business, currentValue: 50_000)
        context.insert(asset)
        try context.save()

        let first = try ManualWealthHistoryService.upsertAssetValue(
            for: asset,
            value: 55_000,
            date: date(2026, 8, 1, hour: 9),
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )
        let second = try ManualWealthHistoryService.upsertAssetValue(
            for: asset,
            value: 57_000,
            date: date(2026, 8, 1, hour: 18),
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )

        XCTAssertEqual(first.id, second.id)
        XCTAssertEqual(second.value, 57_000)
    }

    func testDeletingLatestManualValuationFallsBackToPreviousValue() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let asset = Asset(
            name: "Stanovanje",
            type: .realEstate,
            currentValue: 100_000,
            valuationDate: date(2026, 1, 1)
        )
        context.insert(asset)
        try context.save()
        ManualWealthHistoryService.bootstrapIfNeeded(context: context, now: date(2026, 9, 2), calendar: utcCalendar)

        _ = try ManualWealthHistoryService.upsertAssetValue(
            for: asset,
            value: 120_000,
            date: date(2026, 3, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )
        let latest = try ManualWealthHistoryService.upsertAssetValue(
            for: asset,
            value: 140_000,
            date: date(2026, 6, 1),
            context: context,
            now: date(2026, 9, 2),
            calendar: utcCalendar
        )

        try ManualWealthHistoryService.delete(latest, context: context, now: date(2026, 9, 2))

        XCTAssertEqual(asset.currentValue, 120_000)
        XCTAssertEqual(asset.valuationDate, date(2026, 3, 1))
    }

    func testSystemArchiveSnapshotCannotBeDeleted() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let liability = Liability(name: "Kredit", type: .mortgage, currentBalance: 50_000)
        context.insert(liability)
        try context.save()
        ManualWealthHistoryService.bootstrapIfNeeded(context: context, now: date(2026, 9, 2), calendar: utcCalendar)
        try ManualWealthHistoryService.recordArchiveState(
            archived: true,
            for: liability,
            context: context,
            now: date(2026, 8, 1)
        )

        let snapshots = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        let archived = try XCTUnwrap(snapshots.first(where: { $0.source == .archived }))

        XCTAssertThrowsError(try ManualWealthHistoryService.delete(archived, context: context)) { error in
            XCTAssertEqual(error as? ManualWealthHistoryError, .systemSnapshotReadOnly)
        }
    }

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        return components.date!
    }
}
