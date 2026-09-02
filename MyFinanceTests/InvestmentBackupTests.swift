import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class InvestmentBackupTests: XCTestCase {
    func testVersionSevenBackupRoundTripsSettlementAccountAndTransactions() throws {
        let account = Account(
            name: "Broker",
            type: .investments,
            currencyCode: "EUR",
            openingBalance: 2_000,
            createdAt: date(2026, 1, 1)
        )
        let holding = Holding(
            name: "Vanguard FTSE All-World",
            symbol: "VWCE",
            type: .etf,
            currentPrice: 128.5,
            priceUpdatedAt: date(2026, 8, 30),
            currencyCode: "EUR",
            account: account,
            note: "Dolgoročna pozicija"
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 12.5,
            pricePerUnit: 100,
            fee: 2.5,
            date: date(2026, 1, 15),
            note: "Prvi nakup",
            holding: holding,
            settlementMode: .cashAccount,
            account: account
        )
        let sell = InvestmentTransaction(
            type: .sell,
            quantity: 2.5,
            pricePerUnit: 120,
            fee: 1.5,
            date: date(2026, 7, 1),
            note: "Delna prodaja",
            holding: holding,
            settlementMode: .cashAccount,
            account: account
        )

        let data = try BackupService.makePayloadData(
            accounts: [account],
            categories: [],
            transactions: [],
            snapshots: [],
            holdings: [holding],
            investmentTransactions: [buy, sell],
            baseCurrency: "EUR"
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 9)
        XCTAssertEqual(payload.holdings?.count, 1)
        XCTAssertEqual(payload.holdings?.first?.symbol, "VWCE")
        XCTAssertEqual(payload.holdings?.first?.accountID, account.id)
        XCTAssertEqual(payload.investmentTransactions?.count, 2)
        XCTAssertTrue(payload.investmentTransactions?.allSatisfy {
            $0.settlementModeRawValue == InvestmentSettlementMode.cashAccount.rawValue
                && $0.accountID == account.id
        } ?? false)

        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        try BackupService.restore(payload: payload, context: context)

        let restoredHoldings = try context.fetch(FetchDescriptor<Holding>())
        let restoredTransactions = try context.fetch(FetchDescriptor<InvestmentTransaction>())
        let restoredHolding = try XCTUnwrap(restoredHoldings.first)

        XCTAssertEqual(restoredHolding.symbol, "VWCE")
        XCTAssertEqual(restoredHolding.account?.name, "Broker")
        XCTAssertEqual(restoredTransactions.count, 2)
        XCTAssertTrue(restoredTransactions.allSatisfy {
            $0.settlementMode == .cashAccount && $0.account?.id == account.id
        })
        XCTAssertEqual(
            FinanceCalculator.balance(
                for: try XCTUnwrap(restoredHolding.account),
                transactions: [],
                investmentTransactions: restoredTransactions,
                upTo: date(2026, 8, 30)
            ),
            1_046
        )

        let summary = try InvestmentCalculator.positionSummary(
            for: restoredHolding,
            transactions: restoredTransactions
        )
        XCTAssertEqual(summary.quantity, 10)
        XCTAssertEqual(summary.marketValue, 1_285)
    }

    func testVersionSixRestoreKeepsLegacyInvestmentTransactionsCashNeutral() throws {
        let accountID = UUID()
        let holdingID = UUID()
        let transactionID = UUID()
        let payload = BackupPayload(
            version: 6,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: accountID,
                    name: "Broker",
                    typeRawValue: AccountType.investments.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 1_000,
                    createdAt: date(2026, 1, 1),
                    sortOrder: 0,
                    isArchived: false
                )
            ],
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
                    currentPrice: 100,
                    priceUpdatedAt: date(2026, 2, 1),
                    currencyCode: "EUR",
                    accountID: accountID,
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: date(2026, 1, 1),
                    updatedAt: date(2026, 2, 1)
                )
            ],
            investmentTransactions: [
                BackupInvestmentTransaction(
                    id: transactionID,
                    typeRawValue: InvestmentTransactionType.buy.rawValue,
                    quantity: 5,
                    pricePerUnit: 90,
                    fee: 0,
                    date: date(2026, 1, 10),
                    note: "Legacy",
                    holdingID: holdingID,
                    createdAt: date(2026, 1, 10),
                    updatedAt: date(2026, 1, 10)
                )
            ],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        try BackupService.restore(payload: payload, context: context)

        let accounts = try context.fetch(FetchDescriptor<Account>())
        let investmentTransactions = try context.fetch(FetchDescriptor<InvestmentTransaction>())
        let account = try XCTUnwrap(accounts.first)
        let restored = try XCTUnwrap(investmentTransactions.first)

        XCTAssertEqual(restored.settlementMode, .external)
        XCTAssertNil(restored.account)
        XCTAssertEqual(
            FinanceCalculator.balance(
                for: account,
                transactions: [],
                investmentTransactions: investmentTransactions,
                upTo: date(2026, 2, 1)
            ),
            1_000
        )
    }

    func testVersionSixRejectsOversoldInvestmentHistory() {
        let holdingID = UUID()
        let payload = BackupPayload(
            version: 6,
            exportedAt: .now,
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
                    currentPrice: 100,
                    priceUpdatedAt: .now,
                    currencyCode: "EUR",
                    accountID: nil,
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: .now,
                    updatedAt: .now
                )
            ],
            investmentTransactions: [
                BackupInvestmentTransaction(
                    id: UUID(),
                    typeRawValue: InvestmentTransactionType.buy.rawValue,
                    quantity: 1,
                    pricePerUnit: 90,
                    fee: 0,
                    date: date(2026, 1, 1),
                    note: "",
                    holdingID: holdingID,
                    createdAt: date(2026, 1, 1),
                    updatedAt: date(2026, 1, 1)
                ),
                BackupInvestmentTransaction(
                    id: UUID(),
                    typeRawValue: InvestmentTransactionType.sell.rawValue,
                    quantity: 2,
                    pricePerUnit: 100,
                    fee: 0,
                    date: date(2026, 2, 1),
                    note: "",
                    holdingID: holdingID,
                    createdAt: date(2026, 2, 1),
                    updatedAt: date(2026, 2, 1)
                )
            ],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }


    func testVersionSixRejectsHoldingLinkedToNonInvestmentAccount() {
        let accountID = UUID()
        let holdingID = UUID()
        let payload = BackupPayload(
            version: 6,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: accountID,
                    name: "TRR",
                    typeRawValue: AccountType.checking.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 0,
                    createdAt: .now,
                    sortOrder: 0,
                    isArchived: false
                )
            ],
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
                    symbol: "VWCE",
                    typeRawValue: HoldingType.etf.rawValue,
                    currentPrice: 100,
                    priceUpdatedAt: .now,
                    currencyCode: "EUR",
                    accountID: accountID,
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: .now,
                    updatedAt: .now
                )
            ],
            investmentTransactions: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    func testVersionSevenRejectsCashSettlementLinkedToNonInvestmentAccount() {
        let accountID = UUID()
        let holdingID = UUID()
        let payload = BackupPayload(
            version: 7,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: accountID,
                    name: "TRR",
                    typeRawValue: AccountType.checking.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 1_000,
                    createdAt: date(2026, 1, 1),
                    sortOrder: 0,
                    isArchived: false
                )
            ],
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
                    currentPrice: 100,
                    priceUpdatedAt: date(2026, 2, 1),
                    currencyCode: "EUR",
                    accountID: nil,
                    note: "",
                    isIncludedInNetWorth: true,
                    sortOrder: 0,
                    isArchived: false,
                    createdAt: date(2026, 1, 1),
                    updatedAt: date(2026, 2, 1)
                )
            ],
            investmentTransactions: [
                BackupInvestmentTransaction(
                    id: UUID(),
                    typeRawValue: InvestmentTransactionType.buy.rawValue,
                    quantity: 1,
                    pricePerUnit: 100,
                    fee: 0,
                    date: date(2026, 1, 10),
                    note: "",
                    holdingID: holdingID,
                    settlementModeRawValue: InvestmentSettlementMode.cashAccount.rawValue,
                    accountID: accountID,
                    createdAt: date(2026, 1, 10),
                    updatedAt: date(2026, 1, 10)
                )
            ],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        XCTAssertThrowsError(try BackupService.validate(payload: payload))
    }

    func testVersionFiveRestoreClearsCurrentInvestmentData() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let holding = Holding(name: "Stara pozicija", type: .stock, currentPrice: 10)
        context.insert(holding)
        context.insert(
            InvestmentTransaction(
                type: .buy,
                quantity: 5,
                pricePerUnit: 8,
                holding: holding
            )
        )
        try context.save()

        let legacyPayload = BackupPayload(
            version: 5,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [],
            liabilities: [],
            settings: BackupSettings(
                baseCurrency: "EUR",
                defaultTransactionAccountID: nil
            )
        )

        try BackupService.restore(payload: legacyPayload, context: context)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<InvestmentTransaction>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Holding>()), 0)
    }

    func testVersionSixRejectsMissingInvestmentCollections() {
        let payload = BackupPayload(
            version: 6,
            exportedAt: .now,
            accounts: [],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [],
            assets: [],
            liabilities: [],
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
