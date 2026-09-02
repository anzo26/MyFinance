import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class ManualWealthHistoryBackupTests: XCTestCase {
    func testV9ExportAndRestorePreservesManualWealthHistory() throws {
        let asset = Asset(
            name: "Stanovanje",
            type: .realEstate,
            currentValue: 220_000,
            valuationDate: date(2026, 8, 1)
        )
        let liability = Liability(
            name: "Kredit",
            type: .mortgage,
            currentBalance: 75_000,
            balanceDate: date(2026, 8, 1)
        )
        let assetHistory = [
            AssetValueSnapshot(value: 180_000, date: date(2025, 1, 1), source: .manual, note: "Cenitev 2025", asset: asset),
            AssetValueSnapshot(value: 220_000, date: date(2026, 8, 1), source: .manual, note: "Cenitev 2026", asset: asset)
        ]
        let liabilityHistory = [
            LiabilityBalanceSnapshot(balance: 100_000, date: date(2025, 1, 1), source: .manual, note: "Začetek", liability: liability),
            LiabilityBalanceSnapshot(balance: 75_000, date: date(2026, 8, 1), source: .manual, note: "Po obrokih", liability: liability)
        ]

        let data = try BackupService.makePayloadData(
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            assets: [asset],
            liabilities: [liability],
            holdings: [],
            investmentTransactions: [],
            holdingPriceSnapshots: [],
            assetValueSnapshots: assetHistory,
            liabilityBalanceSnapshots: liabilityHistory,
            baseCurrency: "EUR"
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 9)
        XCTAssertEqual(payload.assetValueSnapshots?.count, 2)
        XCTAssertEqual(payload.liabilityBalanceSnapshots?.count, 2)

        let container = try PersistenceController.makeContainer(inMemory: true)
        try BackupService.restore(payload: payload, context: container.mainContext)

        let restoredAssets = try container.mainContext.fetch(FetchDescriptor<Asset>())
        let restoredLiabilities = try container.mainContext.fetch(FetchDescriptor<Liability>())
        let restoredAssetHistory = try container.mainContext.fetch(FetchDescriptor<AssetValueSnapshot>())
        let restoredLiabilityHistory = try container.mainContext.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())

        XCTAssertEqual(restoredAssets.first?.currentValue, 220_000)
        XCTAssertEqual(restoredLiabilities.first?.currentBalance, 75_000)
        XCTAssertEqual(restoredAssetHistory.count, 2)
        XCTAssertEqual(Set(restoredAssetHistory.map(\.note)), Set(["Cenitev 2025", "Cenitev 2026"]))
        XCTAssertEqual(restoredLiabilityHistory.count, 2)
        XCTAssertEqual(Set(restoredLiabilityHistory.map(\.note)), Set(["Začetek", "Po obrokih"]))
    }

    func testV8RestoreCreatesBaselineManualWealthHistory() throws {
        let assetID = UUID()
        let liabilityID = UUID()
        let payload = BackupPayload(
            version: 8,
            exportedAt: date(2026, 9, 2),
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [
                BackupAsset(
                    id: assetID,
                    name: "Stanovanje",
                    typeRawValue: AssetType.realEstate.rawValue,
                    currentValue: 210_000,
                    purchaseValue: nil,
                    purchaseDate: nil,
                    valuationDate: date(2026, 8, 1),
                    currencyCode: "EUR",
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: date(2025, 1, 1),
                    updatedAt: date(2026, 8, 1)
                )
            ],
            liabilities: [
                BackupLiability(
                    id: liabilityID,
                    name: "Kredit",
                    typeRawValue: LiabilityType.mortgage.rawValue,
                    currentBalance: 80_000,
                    originalAmount: nil,
                    interestRate: nil,
                    monthlyPayment: nil,
                    startDate: nil,
                    maturityDate: nil,
                    balanceDate: date(2026, 8, 1),
                    currencyCode: "EUR",
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: date(2025, 1, 1),
                    updatedAt: date(2026, 8, 1)
                )
            ],
            holdings: [],
            investmentTransactions: [],
            holdingPriceSnapshots: [],
            settings: BackupSettings(baseCurrency: "EUR", defaultTransactionAccountID: nil)
        )

        let container = try PersistenceController.makeContainer(inMemory: true)
        try BackupService.restore(payload: payload, context: container.mainContext)

        let assetHistory = try container.mainContext.fetch(FetchDescriptor<AssetValueSnapshot>())
        let liabilityHistory = try container.mainContext.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        XCTAssertEqual(assetHistory.count, 1)
        XCTAssertEqual(assetHistory.first?.value, 210_000)
        XCTAssertEqual(assetHistory.first?.source, .baseline)
        XCTAssertEqual(liabilityHistory.count, 1)
        XCTAssertEqual(liabilityHistory.first?.balance, 80_000)
        XCTAssertEqual(liabilityHistory.first?.source, .baseline)
    }

    func testV9RejectsOrphanAssetValueSnapshot() throws {
        let payload = BackupPayload(
            version: 9,
            exportedAt: date(2026, 9, 2),
            accounts: [], categories: [], transactions: [], snapshots: [],
            recurringTransactions: [], goals: [], assets: [], liabilities: [], holdings: [],
            investmentTransactions: [], holdingPriceSnapshots: [],
            assetValueSnapshots: [
                BackupAssetValueSnapshot(
                    id: UUID(), value: 10_000, date: date(2026, 8, 1),
                    sourceRawValue: ManualWealthSnapshotSource.manual.rawValue,
                    note: "", assetID: UUID(), createdAt: date(2026, 8, 1), updatedAt: date(2026, 8, 1)
                )
            ],
            liabilityBalanceSnapshots: [],
            settings: BackupSettings(baseCurrency: "EUR", defaultTransactionAccountID: nil)
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    func testV9RequiresBothManualWealthHistoryCollections() throws {
        let payload = BackupPayload(
            version: 9,
            exportedAt: date(2026, 9, 2),
            accounts: [], categories: [], transactions: [], snapshots: [],
            recurringTransactions: [], goals: [], assets: [], liabilities: [], holdings: [],
            investmentTransactions: [], holdingPriceSnapshots: [],
            assetValueSnapshots: nil,
            liabilityBalanceSnapshots: [],
            settings: BackupSettings(baseCurrency: "EUR", defaultTransactionAccountID: nil)
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}
