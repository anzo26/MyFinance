import XCTest
@testable import MyFinance

final class InvestmentAnalyticsTests: XCTestCase {
    func testSnapshotCalculatesTotalProfitAndSimpleReturn() throws {
        let holding = Holding(
            name: "ETF",
            symbol: "TEST",
            type: .etf,
            currentPrice: 120,
            priceUpdatedAt: date(2026, 9, 1)
        )
        let buy = InvestmentTransaction(
            type: .buy,
            quantity: 10,
            pricePerUnit: 100,
            fee: 10,
            date: date(2026, 1, 1),
            holding: holding
        )

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [holding],
            transactions: [buy],
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.marketValue, 1_200)
        XCTAssertEqual(snapshot.remainingCostBasis, 1_010)
        XCTAssertEqual(snapshot.totalProfitLoss, 190)
        XCTAssertEqual(snapshot.lifetimePurchaseCost, 1_010)
        XCTAssertEqual(snapshot.totalReturnPercentage ?? 0, 18.8118811881, accuracy: 0.0001)
    }

    func testPositionAndTypeAllocationsUseCurrentOpenMarketValue() throws {
        let etf = Holding(
            name: "ETF",
            type: .etf,
            currentPrice: 75,
            priceUpdatedAt: date(2026, 9, 1)
        )
        let stock = Holding(
            name: "Stock",
            type: .stock,
            currentPrice: 50,
            priceUpdatedAt: date(2026, 9, 1)
        )
        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 60, date: date(2026, 1, 1), holding: etf),
            InvestmentTransaction(type: .buy, quantity: 5, pricePerUnit: 40, date: date(2026, 1, 1), holding: stock)
        ]

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [etf, stock],
            transactions: transactions,
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        let etfAnalytics = try XCTUnwrap(snapshot.position(id: etf.id))
        let stockAnalytics = try XCTUnwrap(snapshot.position(id: stock.id))
        XCTAssertEqual(etfAnalytics.marketValue, 750)
        XCTAssertEqual(stockAnalytics.marketValue, 250)
        XCTAssertEqual(etfAnalytics.portfolioWeightPercentage, 75, accuracy: 0.0001)
        XCTAssertEqual(stockAnalytics.portfolioWeightPercentage, 25, accuracy: 0.0001)

        XCTAssertEqual(snapshot.typeAllocations.count, 2)
        XCTAssertEqual(snapshot.typeAllocations[0].type, .etf)
        XCTAssertEqual(snapshot.typeAllocations[0].marketValue, 750)
        XCTAssertEqual(snapshot.typeAllocations[0].weightPercentage, 75, accuracy: 0.0001)
    }

    func testLargestBestWorstAndTopThreeConcentration() throws {
        let first = Holding(name: "First", type: .etf, currentPrice: 150, priceUpdatedAt: date(2026, 9, 1))
        let second = Holding(name: "Second", type: .stock, currentPrice: 80, priceUpdatedAt: date(2026, 9, 1))
        let third = Holding(name: "Third", type: .crypto, currentPrice: 110, priceUpdatedAt: date(2026, 9, 1))
        let fourth = Holding(name: "Fourth", type: .fund, currentPrice: 100, priceUpdatedAt: date(2026, 9, 1))

        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 100, date: date(2026, 1, 1), holding: first),
            InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 100, date: date(2026, 1, 1), holding: second),
            InvestmentTransaction(type: .buy, quantity: 5, pricePerUnit: 100, date: date(2026, 1, 1), holding: third),
            InvestmentTransaction(type: .buy, quantity: 2, pricePerUnit: 100, date: date(2026, 1, 1), holding: fourth)
        ]

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [first, second, third, fourth],
            transactions: transactions,
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.largestPosition?.id, first.id)
        XCTAssertEqual(snapshot.bestOpenPosition?.id, first.id)
        XCTAssertEqual(snapshot.worstOpenPosition?.id, second.id)

        let expectedTopThree = (Decimal(1_500 + 800 + 550) / Decimal(3_050) * 100).doubleValue
        XCTAssertEqual(snapshot.topThreeWeightPercentage, expectedTopThree, accuracy: 0.0001)
    }

    func testStatusCountsSeparateOpenClosedAndArchived() throws {
        let open = Holding(name: "Open", type: .etf, currentPrice: 100, priceUpdatedAt: date(2026, 9, 1))
        let closed = Holding(name: "Closed", type: .stock, currentPrice: 100, priceUpdatedAt: date(2026, 9, 1))
        let archived = Holding(name: "Archived", type: .crypto, currentPrice: 100, priceUpdatedAt: date(2026, 9, 1), isArchived: true)

        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 1, pricePerUnit: 90, date: date(2026, 1, 1), holding: open),
            InvestmentTransaction(type: .buy, quantity: 1, pricePerUnit: 90, date: date(2026, 1, 1), holding: closed),
            InvestmentTransaction(type: .sell, quantity: 1, pricePerUnit: 100, date: date(2026, 2, 1), holding: closed),
            InvestmentTransaction(type: .buy, quantity: 1, pricePerUnit: 80, date: date(2026, 1, 1), holding: archived),
            InvestmentTransaction(type: .sell, quantity: 1, pricePerUnit: 90, date: date(2026, 2, 1), holding: archived)
        ]

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [open, closed, archived],
            transactions: transactions,
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.openPositionCount, 1)
        XCTAssertEqual(snapshot.closedPositionCount, 1)
        XCTAssertEqual(snapshot.archivedPositionCount, 1)
        XCTAssertEqual(snapshot.position(id: open.id)?.status, .open)
        XCTAssertEqual(snapshot.position(id: closed.id)?.status, .closed)
        XCTAssertEqual(snapshot.position(id: archived.id)?.status, .archived)
    }

    func testArchivedClosedPositionKeepsLifetimeProfitButNotAllocation() throws {
        let active = Holding(name: "Active", type: .etf, currentPrice: 110, priceUpdatedAt: date(2026, 9, 1))
        let archived = Holding(
            name: "Old",
            type: .stock,
            currentPrice: 120,
            priceUpdatedAt: date(2026, 9, 1),
            isArchived: true
        )
        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 100, date: date(2026, 1, 1), holding: active),
            InvestmentTransaction(type: .buy, quantity: 5, pricePerUnit: 100, date: date(2026, 1, 1), holding: archived),
            InvestmentTransaction(type: .sell, quantity: 5, pricePerUnit: 120, date: date(2026, 2, 1), holding: archived)
        ]

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [active, archived],
            transactions: transactions,
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.realizedProfitLoss, 100)
        XCTAssertEqual(snapshot.totalProfitLoss, 200)
        XCTAssertEqual(snapshot.position(id: active.id)?.portfolioWeightPercentage ?? 0, 100, accuracy: 0.0001)
        XCTAssertEqual(snapshot.position(id: archived.id)?.portfolioWeightPercentage ?? -1, 0, accuracy: 0.0001)
        XCTAssertEqual(snapshot.typeAllocations.count, 1)
        XCTAssertEqual(snapshot.typeAllocations.first?.type, .etf)
    }

    func testStalePriceCountOnlyIncludesOpenPositionsAtThreshold() throws {
        let staleOpen = Holding(
            name: "Stale",
            type: .etf,
            currentPrice: 100,
            priceUpdatedAt: date(2026, 8, 3)
        )
        let freshOpen = Holding(
            name: "Fresh",
            type: .stock,
            currentPrice: 100,
            priceUpdatedAt: date(2026, 9, 1)
        )
        let staleClosed = Holding(
            name: "Closed",
            type: .fund,
            currentPrice: 100,
            priceUpdatedAt: date(2026, 7, 1)
        )
        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 1, pricePerUnit: 90, date: date(2026, 1, 1), holding: staleOpen),
            InvestmentTransaction(type: .buy, quantity: 1, pricePerUnit: 90, date: date(2026, 1, 1), holding: freshOpen),
            InvestmentTransaction(type: .buy, quantity: 1, pricePerUnit: 90, date: date(2026, 1, 1), holding: staleClosed),
            InvestmentTransaction(type: .sell, quantity: 1, pricePerUnit: 100, date: date(2026, 2, 1), holding: staleClosed)
        ]

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [staleOpen, freshOpen, staleClosed],
            transactions: transactions,
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertEqual(snapshot.stalePriceCount, 1)
        XCTAssertTrue(try XCTUnwrap(snapshot.position(id: staleOpen.id)).isPriceStale)
        XCTAssertFalse(try XCTUnwrap(snapshot.position(id: freshOpen.id)).isPriceStale)
        XCTAssertFalse(try XCTUnwrap(snapshot.position(id: staleClosed.id)).isPriceStale)
    }

    func testReturnPercentageIncludesRealizedAndUnrealizedProfit() throws {
        let holding = Holding(name: "Partial", type: .stock, currentPrice: 130, priceUpdatedAt: date(2026, 9, 1))
        let transactions = [
            InvestmentTransaction(type: .buy, quantity: 10, pricePerUnit: 100, date: date(2026, 1, 1), holding: holding),
            InvestmentTransaction(type: .sell, quantity: 4, pricePerUnit: 120, date: date(2026, 2, 1), holding: holding)
        ]

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [holding],
            transactions: transactions,
            asOf: date(2026, 9, 2),
            calendar: calendar
        )
        let item = try XCTUnwrap(snapshot.position(id: holding.id))

        XCTAssertEqual(item.realizedProfitLoss, 80)
        XCTAssertEqual(item.unrealizedProfitLoss, 180)
        XCTAssertEqual(item.totalProfitLoss, 260)
        XCTAssertEqual(item.returnPercentage ?? 0, 26, accuracy: 0.0001)
    }

    func testPositionWithoutBuyHistoryHasNilReturn() throws {
        let holding = Holding(name: "Empty", type: .other, currentPrice: 100, priceUpdatedAt: date(2026, 9, 1))

        let snapshot = try InvestmentAnalytics.snapshot(
            holdings: [holding],
            transactions: [],
            asOf: date(2026, 9, 2),
            calendar: calendar
        )

        XCTAssertNil(snapshot.totalReturnPercentage)
        XCTAssertNil(snapshot.position(id: holding.id)?.returnPercentage)
        XCTAssertEqual(snapshot.closedPositionCount, 1)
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
