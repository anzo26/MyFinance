import XCTest
@testable import MyFinance

final class InvestmentCalculatorTests: XCTestCase {
    func testUnitPriceDerivesPriceFromTotalValue() {
        XCTAssertEqual(
            InvestmentCalculator.unitPrice(totalValue: 1_200, quantity: 10),
            120
        )
        XCTAssertNil(InvestmentCalculator.unitPrice(totalValue: 0, quantity: 10))
        XCTAssertNil(InvestmentCalculator.unitPrice(totalValue: 100, quantity: 0))
    }

    func testExecutionPriceForBuyUsesTotalPaidIncludingFee() {
        XCTAssertEqual(
            InvestmentCalculator.executionPrice(
                type: .buy,
                cashAmount: 1_005,
                quantity: 10,
                fee: 5
            ),
            100
        )
    }

    func testExecutionPriceForSellUsesNetAmountAfterFee() {
        XCTAssertEqual(
            InvestmentCalculator.executionPrice(
                type: .sell,
                cashAmount: 475,
                quantity: 4,
                fee: 5
            ),
            120
        )
    }

    func testExecutionPriceRejectsInvalidSimplifiedInput() {
        XCTAssertNil(
            InvestmentCalculator.executionPrice(
                type: .buy,
                cashAmount: 5,
                quantity: 1,
                fee: 5
            )
        )
        XCTAssertNil(
            InvestmentCalculator.executionPrice(
                type: .buy,
                cashAmount: 100,
                quantity: 0,
                fee: 0
            )
        )
    }

    func testSingleBuyCalculatesQuantityCostBasisAndMarketValue() throws {
        let holding = Holding(
            name: "Vanguard FTSE All-World",
            symbol: "VWCE",
            type: .etf,
            currentPrice: 120
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            fee: 5,
            holding: holding
        )

        let summary = try InvestmentCalculator.positionSummary(
            for: holding,
            transactions: [buy]
        )

        XCTAssertEqual(summary.quantity, 10)
        XCTAssertEqual(summary.remainingCostBasis, 1_005)
        XCTAssertEqual(summary.averageCostPerUnit, Decimal(string: "100.5"))
        XCTAssertEqual(summary.marketValue, 1_200)
        XCTAssertEqual(summary.unrealizedProfitLoss, 195)
        XCTAssertEqual(summary.realizedProfitLoss, 0)
        XCTAssertEqual(summary.totalFees, 5)
    }

    func testMultipleBuysUseWeightedAverageIncludingBuyFees() throws {
        let holding = Holding(name: "ETF", symbol: "ETF", type: .etf, currentPrice: 130)
        let first = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            fee: 10,
            date: date(2026, 1, 1),
            holding: holding,
            createdAt: date(2026, 1, 1)
        )
        let second = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 120,
            fee: 10,
            date: date(2026, 2, 1),
            holding: holding,
            createdAt: date(2026, 2, 1)
        )

        let summary = try InvestmentCalculator.positionSummary(
            for: holding,
            transactions: [second, first]
        )

        XCTAssertEqual(summary.quantity, 20)
        XCTAssertEqual(summary.remainingCostBasis, 2_220)
        XCTAssertEqual(summary.averageCostPerUnit, 111)
        XCTAssertEqual(summary.marketValue, 2_600)
        XCTAssertEqual(summary.unrealizedProfitLoss, 380)
    }

    func testPartialSaleKeepsAverageCostAndCalculatesRealizedProfit() throws {
        let holding = Holding(name: "Stock", symbol: "TEST", type: .stock, currentPrice: 130)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            fee: 0,
            date: date(2026, 1, 1),
            holding: holding,
            createdAt: date(2026, 1, 1)
        )
        let sell = InvestmentTransaction(
            type: .sell,
            quantity: 4,
            pricePerUnit: 120,
            fee: 5,
            date: date(2026, 2, 1),
            holding: holding,
            createdAt: date(2026, 2, 1)
        )

        let summary = try InvestmentCalculator.positionSummary(
            for: holding,
            transactions: [buy, sell]
        )

        XCTAssertEqual(summary.quantity, 6)
        XCTAssertEqual(summary.averageCostPerUnit, 100)
        XCTAssertEqual(summary.remainingCostBasis, 600)
        XCTAssertEqual(summary.realizedProfitLoss, 75)
        XCTAssertEqual(summary.marketValue, 780)
        XCTAssertEqual(summary.unrealizedProfitLoss, 180)
        XCTAssertEqual(summary.totalProfitLoss, 255)
        XCTAssertEqual(summary.totalFees, 5)
    }

    func testFullSaleClosesPositionAndResetsRemainingCostBasis() throws {
        let holding = Holding(name: "Crypto", symbol: "BTC", type: .crypto, currentPrice: 60_000)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 1,
            pricePerUnit: 50_000,
            fee: 50,
            date: date(2026, 1, 1),
            holding: holding,
            createdAt: date(2026, 1, 1)
        )
        let sell = InvestmentTransaction(
            type: .sell,
            quantity: 1,
            pricePerUnit: 55_000,
            fee: 50,
            date: date(2026, 2, 1),
            holding: holding,
            createdAt: date(2026, 2, 1)
        )

        let summary = try InvestmentCalculator.positionSummary(
            for: holding,
            transactions: [buy, sell]
        )

        XCTAssertEqual(summary.quantity, 0)
        XCTAssertEqual(summary.remainingCostBasis, 0)
        XCTAssertEqual(summary.averageCostPerUnit, 0)
        XCTAssertEqual(summary.marketValue, 0)
        XCTAssertEqual(summary.realizedProfitLoss, 4_900)
        XCTAssertTrue(summary.isClosed)
    }

    func testOversellIsRejected() {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 2,
            pricePerUnit: 90,
            holding: holding
        )
        let sell = InvestmentTransaction(
            type: .sell,
            quantity: 3,
            pricePerUnit: 100,
            holding: holding
        )

        XCTAssertThrowsError(
            try InvestmentCalculator.positionSummary(
                for: holding,
                transactions: [buy, sell]
            )
        ) { error in
            XCTAssertEqual(error as? InvestmentCalculationError, .oversoldPosition)
        }
    }

    func testPortfolioSummaryAggregatesPositions() throws {
        let first = Holding(name: "ETF A", type: .etf, currentPrice: 120)
        let second = Holding(name: "Stock B", type: .stock, currentPrice: 50)
        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 100, holding: first),
            InvestmentTransaction(type: .buy, quantity: 20, pricePerUnit: 40, holding: second)
        ]

        let summary = try InvestmentCalculator.portfolioSummary(
            holdings: [first, second],
            transactions: transactions
        )

        XCTAssertEqual(summary.marketValue, 2_200)
        XCTAssertEqual(summary.remainingCostBasis, 1_800)
        XCTAssertEqual(summary.unrealizedProfitLoss, 400)
    }


    func testPortfolioSummaryRetainsArchivedClosedRealizedProfitWhenRequested() throws {
        let holding = Holding(
            name: "Closed ETF",
            type: .etf,
            currentPrice: 120,
            isArchived: true
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            date: date(2026, 1, 1),
            holding: holding
        )
        let sell = InvestmentTransaction(
            type: .sell,
            quantity: 10,
            pricePerUnit: 120,
            date: date(2026, 2, 1),
            holding: holding
        )

        let visibleSummary = try InvestmentCalculator.portfolioSummary(
            holdings: [holding],
            transactions: [buy, sell],
            includeArchived: true
        )
        let defaultSummary = try InvestmentCalculator.portfolioSummary(
            holdings: [holding],
            transactions: [buy, sell]
        )

        XCTAssertEqual(visibleSummary.marketValue, 0)
        XCTAssertEqual(visibleSummary.remainingCostBasis, 0)
        XCTAssertEqual(visibleSummary.realizedProfitLoss, 200)
        XCTAssertEqual(defaultSummary.realizedProfitLoss, 0)
    }

    func testWealthCalculatorIncludesOnlyEligibleInvestmentPositions() {
        let included = Holding(
            name: "Included",
            type: .etf,
            currentPrice: 120,
            priceUpdatedAt: date(2026, 2, 1)
        )
        let excluded = Holding(
            name: "Excluded",
            type: .stock,
            currentPrice: 100,
            priceUpdatedAt: date(2026, 2, 1),
            isIncludedInNetWorth: false
        )
        let archived = Holding(
            name: "Archived",
            type: .stock,
            currentPrice: 100,
            priceUpdatedAt: date(2026, 2, 1),
            isArchived: true
        )
        let transactions = [
            InvestmentTransaction(
                type: .buy,
                quantity: 10,
                pricePerUnit: 100,
                date: date(2026, 1, 1),
                holding: included
            ),
            InvestmentTransaction(
                type: .buy,
                quantity: 10,
                pricePerUnit: 100,
                date: date(2026, 1, 1),
                holding: excluded
            ),
            InvestmentTransaction(
                type: .buy,
                quantity: 10,
                pricePerUnit: 100,
                date: date(2026, 1, 1),
                holding: archived
            )
        ]

        let summary = WealthCalculator.summary(
            accounts: [],
            transactions: [],
            assets: [],
            liabilities: [],
            holdings: [included, excluded, archived],
            investmentTransactions: transactions,
            asOf: date(2026, 3, 1)
        )

        XCTAssertEqual(summary.investmentValue, 1_200)
        XCTAssertEqual(summary.grossAssets, 1_200)
        XCTAssertEqual(summary.netWorth, 1_200)
    }


    func testPositionSummaryAsOfDateIgnoresLaterTrades() throws {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 120)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            date: date(2026, 1, 10),
            holding: holding
        )
        let laterSell = InvestmentTransaction(
            type: .sell,
            quantity: 4,
            pricePerUnit: 110,
            date: date(2026, 4, 10),
            holding: holding
        )

        let summary = try InvestmentCalculator.positionSummary(
            for: holding,
            transactions: [buy, laterSell],
            asOf: date(2026, 3, 1)
        )

        XCTAssertEqual(summary.quantity, 10)
        XCTAssertEqual(summary.remainingCostBasis, 1_000)
        XCTAssertEqual(summary.realizedProfitLoss, 0)
        XCTAssertEqual(summary.marketValue, 1_200)
    }

    func testInvestmentTransactionCashImpactRespectsSettlementMode() {
        let account = Account(name: "Broker", type: .investments)
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 100, account: account)
        let settledBuy = InvestmentTransaction(
            type: .buy,
            quantity: 2,
            pricePerUnit: 100,
            fee: 5,
            holding: holding,
            settlementMode: .cashAccount,
            account: account
        )
        let settledSell = InvestmentTransaction(
            type: .sell,
            quantity: 1,
            pricePerUnit: 120,
            fee: 2,
            holding: holding,
            settlementMode: .cashAccount,
            account: account
        )
        let externalBuy = InvestmentTransaction(
            type: .buy,
            quantity: 1,
            pricePerUnit: 50,
            holding: holding
        )

        XCTAssertEqual(settledBuy.accountCashImpact, -205)
        XCTAssertEqual(settledSell.accountCashImpact, 118)
        XCTAssertEqual(externalBuy.accountCashImpact, 0)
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
