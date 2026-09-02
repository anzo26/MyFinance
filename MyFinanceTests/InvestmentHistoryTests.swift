import XCTest
@testable import MyFinance

final class InvestmentHistoryTests: XCTestCase {
    func testExplicitSnapshotOverridesOlderTradePrice() {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 130)
        let trade = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            date: date(2026, 1, 1),
            holding: holding
        )
        let snapshot = HoldingPriceSnapshot(
            price: 120,
            date: date(2026, 2, 1),
            holding: holding
        )

        let resolved = InvestmentHistory.resolvedPrice(
            for: holding,
            snapshots: [snapshot],
            transactions: [trade],
            asOf: date(2026, 3, 1),
            calendar: calendar
        )

        XCTAssertEqual(resolved?.price, 120)
        XCTAssertEqual(resolved?.source, .snapshot)
    }

    func testExplicitSnapshotWinsOverTradeOnSameCalendarDay() {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 130)
        let trade = InvestmentTransaction(
            type: .buy,
            quantity: 1,
            pricePerUnit: 101,
            date: date(2026, 2, 1, hour: 15),
            holding: holding
        )
        let snapshot = HoldingPriceSnapshot(
            price: 105,
            date: date(2026, 2, 1),
            holding: holding
        )

        let resolved = InvestmentHistory.resolvedPrice(
            for: holding,
            snapshots: [snapshot],
            transactions: [trade],
            asOf: date(2026, 2, 1, hour: 23),
            calendar: calendar
        )

        XCTAssertEqual(resolved?.price, 105)
        XCTAssertEqual(resolved?.source, .snapshot)
    }

    func testTradePriceIsUsedBeforeFirstExplicitSnapshot() {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 130)
        let trade = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            date: date(2026, 1, 10),
            holding: holding
        )
        let laterSnapshot = HoldingPriceSnapshot(
            price: 130,
            date: date(2026, 3, 1),
            holding: holding
        )

        let resolved = InvestmentHistory.resolvedPrice(
            for: holding,
            snapshots: [laterSnapshot],
            transactions: [trade],
            asOf: date(2026, 2, 1),
            calendar: calendar
        )

        XCTAssertEqual(resolved?.price, 100)
        XCTAssertEqual(resolved?.source, .transaction)
    }

    func testPortfolioSnapshotUsesHistoricalQuantityCostBasisAndPrice() throws {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 140)
        let transactions = [
            InvestmentTransaction(
                type: .buy,
                quantity: 10,
                pricePerUnit: 100,
                fee: 5,
                date: date(2026, 1, 1),
                holding: holding
            ),
            InvestmentTransaction(
                type: .sell,
                quantity: 4,
                pricePerUnit: 120,
                fee: 5,
                date: date(2026, 3, 1),
                holding: holding
            )
        ]
        let snapshots = [
            HoldingPriceSnapshot(price: 110, date: date(2026, 2, 1), holding: holding),
            HoldingPriceSnapshot(price: 130, date: date(2026, 4, 1), holding: holding)
        ]

        let beforeSale = try InvestmentHistory.portfolioSnapshot(
            holdings: [holding],
            transactions: transactions,
            priceSnapshots: snapshots,
            asOf: date(2026, 2, 15),
            calendar: calendar
        )
        XCTAssertEqual(beforeSale.marketValue, 1_100)
        XCTAssertEqual(beforeSale.remainingCostBasis, 1_005)
        XCTAssertEqual(beforeSale.realizedProfitLoss, 0)
        XCTAssertEqual(beforeSale.transactionFallbackCount, 0)

        let afterSale = try InvestmentHistory.portfolioSnapshot(
            holdings: [holding],
            transactions: transactions,
            priceSnapshots: snapshots,
            asOf: date(2026, 4, 2),
            calendar: calendar
        )
        XCTAssertEqual(afterSale.marketValue, 780)
        XCTAssertEqual(afterSale.remainingCostBasis, Decimal(string: "603"))
        XCTAssertEqual(afterSale.realizedProfitLoss, 73)
        XCTAssertEqual(afterSale.unrealizedProfitLoss, 177)
    }

    func testPortfolioSnapshotCountsTradeFallbackWithoutInventingPrice() throws {
        let holding = Holding(name: "Stock", type: .stock, currentPrice: 150)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 2,
            pricePerUnit: 80,
            date: date(2026, 1, 1),
            holding: holding
        )

        let snapshot = try InvestmentHistory.portfolioSnapshot(
            holdings: [holding],
            transactions: [buy],
            priceSnapshots: [],
            asOf: date(2026, 2, 1),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.marketValue, 160)
        XCTAssertEqual(snapshot.transactionFallbackCount, 1)
        XCTAssertEqual(snapshot.unknownPriceCount, 0)
        XCTAssertTrue(snapshot.isComplete)
    }

    func testFinancialNetWorthAddsHistoricalInvestmentValueToBrokerCash() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 120, account: broker)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 5,
            pricePerUnit: 100,
            fee: 5,
            date: date(2026, 1, 10),
            holding: holding,
            settlementMode: .cashAccount,
            account: broker
        )
        let price = HoldingPriceSnapshot(
            price: 110,
            date: date(2026, 2, 1),
            holding: holding
        )

        let value = InvestmentHistory.financialNetWorth(
            accounts: [broker],
            financeTransactions: [],
            holdings: [holding],
            investmentTransactions: [buy],
            priceSnapshots: [price],
            asOf: date(2026, 2, 2),
            calendar: calendar
        )

        XCTAssertEqual(value, 1_045) // 495 broker cash + 550 market value
    }

    func testFinancialNetWorthExcludesHoldingOptedOutOfNetWorth() {
        let broker = Account(
            name: "Broker",
            type: .investments,
            openingBalance: 1_000,
            createdAt: date(2026, 1, 1)
        )
        let holding = Holding(
            name: "ETF",
            type: .etf,
            currentPrice: 120,
            account: broker,
            isIncludedInNetWorth: false
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 5,
            pricePerUnit: 100,
            date: date(2026, 1, 1),
            holding: holding,
            settlementMode: .external
        )
        let price = HoldingPriceSnapshot(price: 120, date: date(2026, 2, 1), holding: holding)

        let value = InvestmentHistory.financialNetWorth(
            accounts: [broker],
            financeTransactions: [],
            holdings: [holding],
            investmentTransactions: [buy],
            priceSnapshots: [price],
            asOf: date(2026, 2, 2),
            calendar: calendar
        )

        XCTAssertEqual(value, 1_000)
    }

    func testHistoryAlwaysIncludesRequestedEndDate() throws {
        let holding = Holding(name: "ETF", type: .etf, currentPrice: 120)
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 1,
            pricePerUnit: 100,
            date: date(2026, 1, 1),
            holding: holding
        )
        let end = date(2026, 9, 2)

        let points = try InvestmentHistory.history(
            holdings: [holding],
            transactions: [buy],
            priceSnapshots: [],
            period: .threeMonths,
            endingAt: end,
            calendar: calendar
        )

        XCTAssertEqual(points.last?.date, end)
        XCTAssertTrue(points.allSatisfy(\.isComplete))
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
