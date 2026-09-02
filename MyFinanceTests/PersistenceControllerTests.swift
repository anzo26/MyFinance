import Foundation
import SwiftData
import XCTest
@testable import MyFinance

@MainActor
final class PersistenceControllerTests: XCTestCase {
    func testCurrentContainerStoresAndFetchesWealthAndInvestmentModels() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        XCTAssertNil(container.migrationPlan)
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
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 2_000
        )
        context.insert(broker)

        let holding = Holding(
            name: "Vanguard FTSE All-World",
            symbol: "VWCE",
            type: .etf,
            currentPrice: 120,
            account: broker
        )
        context.insert(holding)
        context.insert(
            InvestmentTransaction(
                type: .buy,
                quantity: 10,
                pricePerUnit: 100,
                holding: holding,
                settlementMode: .cashAccount,
                account: broker
            )
        )
        context.insert(
            HoldingPriceSnapshot(
                price: 120,
                date: Date(timeIntervalSince1970: 1_700_000_000),
                holding: holding
            )
        )

        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Asset>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Liability>()), 1)

        let holdings = try context.fetch(FetchDescriptor<Holding>())
        let investmentTransactions = try context.fetch(FetchDescriptor<InvestmentTransaction>())

        XCTAssertEqual(holdings.count, 1)
        XCTAssertEqual(holdings.first?.symbol, "VWCE")
        XCTAssertEqual(investmentTransactions.count, 1)
        XCTAssertEqual(investmentTransactions.first?.holding?.id, holding.id)
        XCTAssertEqual(investmentTransactions.first?.settlementMode, .cashAccount)
        XCTAssertEqual(investmentTransactions.first?.account?.id, broker.id)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HoldingPriceSnapshot>()), 1)
    }

    func testInternalInvestmentsStoreMigratesAndCanBootstrapPriceHistory() throws {
        let directoryURL = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let storeURL = directoryURL.appendingPathComponent("InvestmentsV31.store")
        let configurationName = "InvestmentsToPriceHistoryMigrationTest"

        try createInternalInvestmentsStore(
            at: storeURL,
            configurationName: configurationName
        )

        let migratedContainer = try makeCurrentDiskContainer(
            storeURL: storeURL,
            configurationName: configurationName
        )
        let context = migratedContainer.mainContext

        let holdings = try context.fetch(FetchDescriptor<Holding>())
        let transactions = try context.fetch(FetchDescriptor<InvestmentTransaction>())
        XCTAssertEqual(holdings.count, 1)
        XCTAssertEqual(holdings.first?.symbol, "VWCE")
        XCTAssertEqual(transactions.count, 1)
        XCTAssertEqual(transactions.first?.settlementMode, .cashAccount)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HoldingPriceSnapshot>()), 0)

        HoldingPriceHistoryService.bootstrapIfNeeded(
            context: context,
            now: Date(timeIntervalSince1970: 1_800_000_000)
        )

        let prices = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        XCTAssertEqual(prices.count, 1)
        XCTAssertEqual(prices.first?.holding?.id, holdings.first?.id)
        XCTAssertEqual(prices.first?.price, 120)
        XCTAssertEqual(prices.first?.source, .baseline)
    }

    func testReleasedV1StyleStoreAutomaticallyMigratesAndPreservesData() throws {
        let directoryURL = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let storeURL = directoryURL.appendingPathComponent("Legacy.store")
        let configurationName = "LegacyMigrationTest"

        try createReleasedV1StyleStore(
            at: storeURL,
            configurationName: configurationName
        )

        let migratedContainer = try makeCurrentDiskContainer(
            storeURL: storeURL,
            configurationName: configurationName
        )
        let context = migratedContainer.mainContext

        let accounts = try context.fetch(FetchDescriptor<Account>())
        let categories = try context.fetch(FetchDescriptor<MyFinance.Category>())
        let transactions = try context.fetch(FetchDescriptor<FinanceTransaction>())

        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(transactions.count, 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Asset>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Liability>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Holding>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<InvestmentTransaction>()), 0)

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

    func testInternalWealthStoreAutomaticallyMigratesAndPreservesWealthData() throws {
        let directoryURL = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let storeURL = directoryURL.appendingPathComponent("WealthV2.store")
        let configurationName = "WealthToInvestmentsMigrationTest"

        try createInternalWealthStore(
            at: storeURL,
            configurationName: configurationName
        )

        let migratedContainer = try makeCurrentDiskContainer(
            storeURL: storeURL,
            configurationName: configurationName
        )
        let context = migratedContainer.mainContext

        let accounts = try context.fetch(FetchDescriptor<Account>())
        let assets = try context.fetch(FetchDescriptor<Asset>())
        let liabilities = try context.fetch(FetchDescriptor<Liability>())

        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(accounts.first?.name, "Broker cash")
        XCTAssertEqual(assets.count, 1)
        XCTAssertEqual(assets.first?.name, "Stanovanje")
        XCTAssertEqual(assets.first?.currentValue, 200_000)
        XCTAssertEqual(liabilities.count, 1)
        XCTAssertEqual(liabilities.first?.currentBalance, 80_000)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Holding>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<InvestmentTransaction>()), 0)
    }

    func testHistoricalValuationStoreMigratesAndBootstrapsManualWealthHistory() throws {
        let directoryURL = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let storeURL = directoryURL.appendingPathComponent("HistoricalV32.store")
        let configurationName = "HistoricalToFullNetWorthMigrationTest"

        try createHistoricalValuationStore(
            at: storeURL,
            configurationName: configurationName
        )

        let migratedContainer = try makeCurrentDiskContainer(
            storeURL: storeURL,
            configurationName: configurationName
        )
        let context = migratedContainer.mainContext

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Asset>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Liability>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<AssetValueSnapshot>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<LiabilityBalanceSnapshot>()), 0)

        ManualWealthHistoryService.bootstrapIfNeeded(
            context: context,
            now: Date(timeIntervalSince1970: 1_800_000_000)
        )

        let assetSnapshots = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
        let liabilitySnapshots = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        XCTAssertEqual(assetSnapshots.count, 1)
        XCTAssertEqual(assetSnapshots.first?.value, 205_000)
        XCTAssertEqual(assetSnapshots.first?.source, .baseline)
        XCTAssertEqual(liabilitySnapshots.count, 1)
        XCTAssertEqual(liabilitySnapshots.first?.balance, 77_000)
        XCTAssertEqual(liabilitySnapshots.first?.source, .baseline)
    }

    func testCurrentSchemaStillContainsExistingV1Models() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        context.insert(Account(name: "TRR", type: .checking))
        context.insert(MyFinance.Category(name: "Hrana", icon: "fork.knife", type: .expense))
        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Account>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<MyFinance.Category>()), 1)
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )
        return directoryURL
    }

    private func makeCurrentDiskContainer(
        storeURL: URL,
        configurationName: String
    ) throws -> ModelContainer {
        let schema = MyFinanceSchema.make()
        let configuration = ModelConfiguration(
            configurationName,
            schema: schema,
            url: storeURL
        )
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }

    private func createHistoricalValuationStore(
        at storeURL: URL,
        configurationName: String
    ) throws {
        let historicalSchema = Schema(
            [
                Account.self,
                MyFinance.Category.self,
                FinanceTransaction.self,
                BalanceSnapshot.self,
                RecurringTransaction.self,
                FinancialGoal.self,
                Asset.self,
                Liability.self,
                Holding.self,
                InvestmentTransaction.self,
                HoldingPriceSnapshot.self
            ],
            version: Schema.Version(3, 2, 0)
        )
        let configuration = ModelConfiguration(
            configurationName,
            schema: historicalSchema,
            url: storeURL
        )
        let container = try ModelContainer(
            for: historicalSchema,
            configurations: [configuration]
        )
        let context = container.mainContext

        context.insert(
            Asset(
                name: "Stanovanje",
                type: .realEstate,
                currentValue: 205_000,
                valuationDate: Date(timeIntervalSince1970: 1_750_000_000)
            )
        )
        context.insert(
            Liability(
                name: "Kredit",
                type: .mortgage,
                currentBalance: 77_000,
                balanceDate: Date(timeIntervalSince1970: 1_750_000_000)
            )
        )
        try context.save()
    }

    private func createReleasedV1StyleStore(
        at storeURL: URL,
        configurationName: String
    ) throws {
        let legacySchema = Schema(
            [
                Account.self,
                MyFinance.Category.self,
                FinanceTransaction.self,
                BalanceSnapshot.self,
                RecurringTransaction.self,
                FinancialGoal.self
            ],
            version: Schema.Version(1, 0, 0)
        )
        let configuration = ModelConfiguration(
            configurationName,
            schema: legacySchema,
            url: storeURL
        )
        let container = try ModelContainer(
            for: legacySchema,
            configurations: [configuration]
        )
        let context = container.mainContext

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

        context.insert(account)
        context.insert(category)
        context.insert(transaction)
        try context.save()
    }

    private func createInternalInvestmentsStore(
        at storeURL: URL,
        configurationName: String
    ) throws {
        let investmentsSchema = Schema(
            [
                Account.self,
                MyFinance.Category.self,
                FinanceTransaction.self,
                BalanceSnapshot.self,
                RecurringTransaction.self,
                FinancialGoal.self,
                Asset.self,
                Liability.self,
                Holding.self,
                InvestmentTransaction.self
            ],
            version: Schema.Version(3, 1, 0)
        )
        let configuration = ModelConfiguration(
            configurationName,
            schema: investmentsSchema,
            url: storeURL
        )
        let container = try ModelContainer(
            for: investmentsSchema,
            configurations: [configuration]
        )
        let context = container.mainContext

        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 2_000,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let holding = Holding(
            name: "Vanguard FTSE All-World",
            symbol: "VWCE",
            type: .etf,
            currentPrice: 120,
            priceUpdatedAt: Date(timeIntervalSince1970: 1_750_000_000),
            account: broker
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            date: Date(timeIntervalSince1970: 1_710_000_000),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )

        context.insert(broker)
        context.insert(holding)
        context.insert(buy)
        try context.save()
    }

    private func createInternalWealthStore(
        at storeURL: URL,
        configurationName: String
    ) throws {
        let wealthSchema = Schema(
            [
                Account.self,
                MyFinance.Category.self,
                FinanceTransaction.self,
                BalanceSnapshot.self,
                RecurringTransaction.self,
                FinancialGoal.self,
                Asset.self,
                Liability.self
            ],
            version: Schema.Version(2, 0, 0)
        )
        let configuration = ModelConfiguration(
            configurationName,
            schema: wealthSchema,
            url: storeURL
        )
        let container = try ModelContainer(
            for: wealthSchema,
            configurations: [configuration]
        )
        let context = container.mainContext

        context.insert(
            Account(
                name: "Broker cash",
                type: .investments,
                openingBalance: 500
            )
        )
        context.insert(
            Asset(
                name: "Stanovanje",
                type: .realEstate,
                currentValue: 200_000
            )
        )
        context.insert(
            Liability(
                name: "Kredit",
                type: .mortgage,
                currentBalance: 80_000
            )
        )
        try context.save()
    }
}
