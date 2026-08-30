import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class PersistenceControllerTests: XCTestCase {
    func testV2ContainerStoresAndFetchesNewModels() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        context.insert(
            Asset(
                name: "Stanovanje",
                type: .realEstate,
                currentValue: 250_000
            )
        )
        context.insert(
            Liability(
                name: "Stanovanjski kredit",
                type: .mortgage,
                currentBalance: 120_000
            )
        )

        try context.save()

        let assets = try context.fetch(FetchDescriptor<Asset>())
        let liabilities = try context.fetch(FetchDescriptor<Liability>())

        XCTAssertEqual(assets.count, 1)
        XCTAssertEqual(assets.first?.name, "Stanovanje")
        XCTAssertEqual(liabilities.count, 1)
        XCTAssertEqual(liabilities.first?.name, "Stanovanjski kredit")
    }

    func testLegacyUnversionedStoreMigratesToV2AndPreservesData() throws {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let storeURL = directoryURL.appendingPathComponent("Legacy.store")
        let configurationName = "LegacyMigrationTest"

        try createLegacyStore(
            at: storeURL,
            configurationName: configurationName
        )

        let v2Schema = Schema(versionedSchema: MyFinanceSchemaV2.self)
        let v2Configuration = ModelConfiguration(
            configurationName,
            schema: v2Schema,
            url: storeURL
        )
        let migratedContainer = try ModelContainer(
            for: v2Schema,
            migrationPlan: MyFinanceMigrationPlan.self,
            configurations: [v2Configuration]
        )
        let migratedContext = migratedContainer.mainContext

        let accounts = try migratedContext.fetch(FetchDescriptor<Account>())
        let categories = try migratedContext.fetch(FetchDescriptor<MyFinance.Category>())
        let transactions = try migratedContext.fetch(FetchDescriptor<FinanceTransaction>())
        let assets = try migratedContext.fetch(FetchDescriptor<Asset>())
        let liabilities = try migratedContext.fetch(FetchDescriptor<Liability>())

        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(transactions.count, 1)
        XCTAssertEqual(assets.count, 0)
        XCTAssertEqual(liabilities.count, 0)

        let category = try XCTUnwrap(categories.first)
        XCTAssertEqual(category.sortOrder, 4)
        XCTAssertEqual(category.colorKey, CategoryColor.orange.rawValue)

        let transaction = try XCTUnwrap(transactions.first)
        XCTAssertEqual(transaction.note, "Kosilo s prijatelji")

        let account = try XCTUnwrap(accounts.first)
        XCTAssertEqual(
            FinanceCalculator.balance(
                for: account,
                transactions: transactions,
                upTo: Date(timeIntervalSince1970: 1_700_172_800)
            ),
            8_450
        )
    }

    func testV2SchemaContainsTheExistingV1Models() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        context.insert(Account(name: "TRR", type: .checking))
        context.insert(MyFinance.Category(name: "Hrana", icon: "fork.knife", type: .expense))
        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Account>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<MyFinance.Category>()), 1)
    }

    private func createLegacyStore(
        at storeURL: URL,
        configurationName: String
    ) throws {
        let legacySchema = Schema([
            Account.self,
            MyFinance.Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self,
            FinancialGoal.self
        ])
        let legacyConfiguration = ModelConfiguration(
            configurationName,
            schema: legacySchema,
            url: storeURL
        )
        let legacyContainer = try ModelContainer(
            for: legacySchema,
            configurations: [legacyConfiguration]
        )
        let legacyContext = legacyContainer.mainContext
        let account = Account(
            name: "TRR",
            type: .checking,
            openingBalance: 8_500,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let category = MyFinance.Category(
            name: "Hrana",
            icon: "fork.knife",
            type: .expense,
            sortOrder: 4,
            colorKey: CategoryColor.orange.rawValue
        )
        let transaction = FinanceTransaction(
            type: .expense,
            amount: 50,
            date: Date(timeIntervalSince1970: 1_700_086_400),
            note: "Kosilo s prijatelji",
            account: account,
            category: category
        )

        legacyContext.insert(account)
        legacyContext.insert(category)
        legacyContext.insert(transaction)
        try legacyContext.save()
    }
}
