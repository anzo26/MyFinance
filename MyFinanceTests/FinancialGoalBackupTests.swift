import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class FinancialGoalBackupTests: XCTestCase {
    func testGoalIsIncludedInVersionFourBackupPayload() throws {
        let account = Account(
            name: "Varčevanje",
            type: .savings,
            currencyCode: "EUR",
            openingBalance: 2_000
        )
        let goal = FinancialGoal(
            name: "Rezerva",
            icon: "shield.fill",
            color: .teal,
            targetAmount: 10_000,
            currencyCode: "EUR",
            trackingMode: .accountBalance,
            targetDate: Date(timeIntervalSince1970: 1_800_000_000),
            linkedAccount: account
        )

        let data = try BackupService.makePayloadData(
            accounts: [account],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [goal],
            baseCurrency: "EUR",
            defaultTransactionAccountID: account.id
        )
        let payload = try BackupService.decodePayloadData(data)

        XCTAssertEqual(payload.version, 4)
        XCTAssertEqual(payload.goals?.count, 1)
        XCTAssertEqual(payload.goals?.first?.id, goal.id)
        XCTAssertEqual(payload.goals?.first?.linkedAccountID, account.id)
        XCTAssertEqual(payload.goals?.first?.trackingModeRawValue, GoalTrackingMode.accountBalance.rawValue)
        XCTAssertEqual(payload.settings?.baseCurrency, "EUR")
        XCTAssertEqual(payload.settings?.defaultTransactionAccountID, account.id)
    }

    func testRestoreRecreatesGoalAndLinkedAccount() throws {
        let schema = Schema([
            Account.self,
            Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self,
            FinancialGoal.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext

        let accountID = UUID()
        let goalID = UUID()
        let payload = BackupPayload(
            version: 3,
            exportedAt: .now,
            accounts: [
                BackupAccount(
                    id: accountID,
                    name: "Varčevanje",
                    typeRawValue: AccountType.savings.rawValue,
                    currencyCode: "EUR",
                    openingBalance: 2_500,
                    createdAt: .now,
                    sortOrder: 0,
                    isArchived: false
                )
            ],
            categories: [],
            transactions: [],
            snapshots: [],
            recurringTransactions: [],
            goals: [
                BackupFinancialGoal(
                    id: goalID,
                    name: "Rezerva",
                    icon: "shield.fill",
                    colorRawValue: GoalColor.teal.rawValue,
                    targetAmount: 10_000,
                    manualCurrentAmount: 0,
                    currencyCode: "EUR",
                    trackingModeRawValue: GoalTrackingMode.accountBalance.rawValue,
                    targetDate: nil,
                    sortOrder: 0,
                    isArchived: false,
                    linkedAccountID: accountID,
                    createdAt: .now,
                    updatedAt: .now
                )
            ]
        )

        try BackupService.restore(payload: payload, context: context)

        let restoredGoals = try context.fetch(FetchDescriptor<FinancialGoal>())
        XCTAssertEqual(restoredGoals.count, 1)
        XCTAssertEqual(restoredGoals.first?.id, goalID)
        XCTAssertEqual(restoredGoals.first?.name, "Rezerva")
        XCTAssertEqual(restoredGoals.first?.trackingMode, .accountBalance)
        XCTAssertEqual(restoredGoals.first?.linkedAccount?.id, accountID)
    }
}
