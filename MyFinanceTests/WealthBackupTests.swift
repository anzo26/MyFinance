import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class WealthBackupTests: XCTestCase {
    func testVersionSixBackupIncludesWealthCollections() throws {
        let asset = Asset(
            name: "Stanovanje",
            type: .realEstate,
            currentValue: 220_000,
            purchaseValue: 180_000,
            purchaseDate: date(2021, 6, 15),
            valuationDate: date(2026, 8, 30),
            currencyCode: "EUR",
            note: "Ročna cenitev"
        )
        let liability = Liability(
            name: "Stanovanjski kredit",
            type: .mortgage,
            currentBalance: 92_000,
            originalAmount: 140_000,
            interestRate: Decimal(string: "2.8"),
            monthlyPayment: 620,
            startDate: date(2021, 6, 15),
            maturityDate: date(2046, 6, 15),
            balanceDate: date(2026, 8, 30),
            currencyCode: "EUR"
        )

        let data = try BackupService.makePayloadData(
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            assets: [asset],
            liabilities: [liability],
            baseCurrency: "EUR"
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 8)
        XCTAssertEqual(payload.assets?.count, 1)
        XCTAssertEqual(payload.assets?.first?.id, asset.id)
        XCTAssertEqual(payload.assets?.first?.currentValue, 220_000)
        XCTAssertEqual(payload.liabilities?.count, 1)
        XCTAssertEqual(payload.liabilities?.first?.id, liability.id)
        XCTAssertEqual(payload.liabilities?.first?.currentBalance, 92_000)
        XCTAssertEqual(payload.holdings?.count, 0)
        XCTAssertEqual(payload.investmentTransactions?.count, 0)
    }

    func testRestoreRecreatesAssetsAndLiabilities() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let assetID = UUID()
        let liabilityID = UUID()

        let payload = BackupPayload(
            version: 5,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [
                BackupAsset(
                    id: assetID,
                    name: "Avto",
                    typeRawValue: AssetType.vehicle.rawValue,
                    currentValue: 18_500,
                    purchaseValue: 26_000,
                    purchaseDate: date(2024, 4, 1),
                    valuationDate: date(2026, 8, 30),
                    currencyCode: "EUR",
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 2,
                    isArchived: false,
                    createdAt: date(2024, 4, 1),
                    updatedAt: date(2026, 8, 30)
                )
            ],
            liabilities: [
                BackupLiability(
                    id: liabilityID,
                    name: "Kredit za avto",
                    typeRawValue: LiabilityType.vehicleLoan.rawValue,
                    currentBalance: 7_200,
                    originalAmount: 15_000,
                    interestRate: Decimal(string: "4.2"),
                    monthlyPayment: 310,
                    startDate: date(2024, 4, 1),
                    maturityDate: date(2029, 4, 1),
                    balanceDate: date(2026, 8, 30),
                    currencyCode: "EUR",
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 1,
                    isArchived: false,
                    createdAt: date(2024, 4, 1),
                    updatedAt: date(2026, 8, 30)
                )
            ],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        try BackupService.restore(payload: payload, context: context)

        let restoredAssets = try context.fetch(FetchDescriptor<Asset>())
        let restoredLiabilities = try context.fetch(FetchDescriptor<Liability>())

        XCTAssertEqual(restoredAssets.count, 1)
        XCTAssertEqual(restoredAssets.first?.id, assetID)
        XCTAssertEqual(restoredAssets.first?.type, .vehicle)
        XCTAssertEqual(restoredAssets.first?.sortOrder, 2)
        XCTAssertEqual(restoredLiabilities.count, 1)
        XCTAssertEqual(restoredLiabilities.first?.id, liabilityID)
        XCTAssertEqual(restoredLiabilities.first?.type, .vehicleLoan)
        XCTAssertEqual(restoredLiabilities.first?.monthlyPayment, 310)
    }

    func testLegacyVersionFourRestoreClearsCurrentWealthItems() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        context.insert(Asset(name: "Staro premoženje", type: .other, currentValue: 1_000))
        context.insert(Liability(name: "Star dolg", type: .other, currentBalance: 400))
        try context.save()

        let legacyPayload = BackupPayload(
            version: 4,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        try BackupService.restore(payload: legacyPayload, context: context)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Asset>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Liability>()), 0)
    }

    func testVersionFiveRejectsMissingWealthCollections() {
        let payload = BackupPayload(
            version: 5,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    func testVersionFiveRejectsWealthCurrencyMismatch() {
        let payload = BackupPayload(
            version: 5,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [
                BackupAsset(
                    id: UUID(),
                    name: "USD premoženje",
                    typeRawValue: AssetType.other.rawValue,
                    currentValue: 1_000,
                    purchaseValue: nil,
                    purchaseDate: nil,
                    valuationDate: .now,
                    currencyCode: "USD",
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: .now,
                    updatedAt: .now
                )
            ],
            liabilities: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(
            from: DateComponents(
                timeZone: calendar.timeZone,
                year: year,
                month: month,
                day: day
            )
        )!
    }
}
