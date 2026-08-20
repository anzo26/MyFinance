import Foundation
import XCTest

@testable import MyFinance

@MainActor
final class BackupSettingsTests: XCTestCase {
    func testVersionFourBackupIncludesRestorablePreferences() throws {
        let account = Account(
            name: "TRR",
            type: .checking,
            currencyCode: "USD",
            createdAt: date(2026, 1, 1)
        )

        let data = try BackupService.makePayloadData(
            accounts: [account],
            categories: [],
            transactions: [],
            snapshots: [],
            baseCurrency: "usd",
            defaultTransactionAccountID: account.id
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 4)
        XCTAssertEqual(payload.settings?.baseCurrency, "USD")
        XCTAssertEqual(payload.settings?.defaultTransactionAccountID, account.id)
        XCTAssertEqual(BackupService.preferredBaseCurrency(from: payload), "USD")
        XCTAssertEqual(BackupService.preferredDefaultAccountID(from: payload), account.id)
    }

    func testLegacyVersionThreeBackupInfersBaseCurrency() {
        let payload = BackupPayload(
            version: 3,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: UUID(),
                    name: "TRR",
                    typeRawValue: AccountType.checking.rawValue,
                    currencyCode: "GBP",
                    openingBalance: 0,
                    createdAt: date(2026, 1, 1),
                    sortOrder: 0,
                    isArchived: false
                )
            ],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: []
        )

        XCTAssertEqual(BackupService.preferredBaseCurrency(from: payload), "GBP")
        XCTAssertNil(BackupService.preferredDefaultAccountID(from: payload))
    }

    func testExportRejectsCategoryTypeMismatch() {
        let account = Account(
            name: "TRR",
            type: .checking,
            createdAt: date(2026, 1, 1)
        )
        let invalidCategory = Category(
            name: "Plača",
            icon: "briefcase",
            type: .income
        )
        let transaction = FinanceTransaction(
            type: .expense,
            amount: 20,
            date: date(2026, 2, 1),
            account: account,
            category: invalidCategory
        )

        XCTAssertThrowsError(
            try BackupService.makePayloadData(
                accounts: [account],
                categories: [invalidCategory],
                transactions: [transaction],
                snapshots: []
            )
        )
    }

    func testExportRejectsTransactionBeforeAccountStart() {
        let account = Account(
            name: "TRR",
            type: .checking,
            createdAt: date(2026, 8, 20)
        )
        let category = Category(
            name: "Hrana",
            icon: "fork.knife",
            type: .expense
        )
        let transaction = FinanceTransaction(
            type: .expense,
            amount: 20,
            date: date(2026, 8, 19),
            account: account,
            category: category
        )

        XCTAssertThrowsError(
            try BackupService.makePayloadData(
                accounts: [account],
                categories: [category],
                transactions: [transaction],
                snapshots: []
            )
        )
    }

    func testVersionFourRejectsArchivedDefaultAccount() {
        let accountID = UUID()
        let payload = BackupPayload(
            version: 4,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: accountID,
                    name: "Stari TRR",
                    typeRawValue: AccountType.checking.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 0,
                    createdAt: date(2026, 1, 1),
                    sortOrder: 0,
                    isArchived: true
                )
            ],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: accountID
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    func testVersionFourRejectsMixedCurrencies() {
        let payload = BackupPayload(
            version: 4,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: UUID(),
                    name: "TRR",
                    typeRawValue: AccountType.checking.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 0,
                    createdAt: date(2026, 1, 1),
                    sortOrder: 0,
                    isArchived: false
                ),
                BackupAccount(
                    id: UUID(),
                    name: "USD račun",
                    typeRawValue: AccountType.savings.rawValue,
                    currencyCode: "USD",
                    openingBalance: 0,
                    createdAt: date(2026, 1, 1),
                    sortOrder: 1,
                    isArchived: false
                ),
            ],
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
