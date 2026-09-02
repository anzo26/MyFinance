import Foundation
import SwiftData
import SwiftUI

struct PortfolioAnalyticsView: View {
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var holdings: [Holding]
    @Query(sort: \InvestmentTransaction.date)
    private var investmentTransactions: [InvestmentTransaction]

    private var snapshot: InvestmentAnalyticsSnapshot? {
        try? InvestmentAnalytics.snapshot(
            holdings: holdings,
            transactions: investmentTransactions
        )
    }

    private var holdingByID: [UUID: Holding] {
        Dictionary(uniqueKeysWithValues: holdings.map { ($0.id, $0) })
    }

    var body: some View {
        List {
            if let snapshot {
                Section {
                    overviewCard(snapshot)

                    NavigationLink {
                        PortfolioHistoryView()
                    } label: {
                        Label("Zgodovina portfelja", systemImage: "chart.xyaxis.line")
                            .font(.subheadline.weight(.semibold))
                    }
                }

                if snapshot.openPositionCount > 0 {
                    Section("Razporeditev po pozicijah") {
                        ForEach(openPositionsByWeight(snapshot)) { item in
                            if let holding = holdingByID[item.id] {
                                NavigationLink {
                                    HoldingDetailView(holding: holding)
                                } label: {
                                    allocationRow(
                                        title: holding.symbol.isEmpty ? holding.name : holding.symbol,
                                        subtitle: holding.symbol.isEmpty ? holding.type.title : holding.name,
                                        value: item.marketValue,
                                        weight: item.portfolioWeightPercentage
                                    )
                                }
                            }
                        }
                    }

                    Section("Razporeditev po vrstah") {
                        ForEach(snapshot.typeAllocations) { allocation in
                            allocationRow(
                                title: allocation.type.title,
                                subtitle: positionCountText(allocation.positionCount),
                                value: allocation.marketValue,
                                weight: allocation.weightPercentage
                            )
                        }
                    }

                    Section("Uspešnost in tveganje") {
                        if let largest = snapshot.largestPosition,
                           let holding = holdingByID[largest.id] {
                            insightRow(
                                systemImage: "circle.grid.cross",
                                title: "Največja pozicija",
                                name: holding.symbol.isEmpty ? holding.name : holding.symbol,
                                detail: protectedPercentage(largest.portfolioWeightPercentage)
                            )
                        }

                        if let best = snapshot.bestOpenPosition,
                           let holding = holdingByID[best.id] {
                            insightRow(
                                systemImage: "arrow.up.right.circle",
                                title: "Najboljši donos",
                                name: holding.symbol.isEmpty ? holding.name : holding.symbol,
                                detail: protectedSignedPercentage(best.returnPercentage)
                            )
                        }

                        if let worst = snapshot.worstOpenPosition,
                           let holding = holdingByID[worst.id] {
                            insightRow(
                                systemImage: "arrow.down.right.circle",
                                title: "Najslabši donos",
                                name: holding.symbol.isEmpty ? holding.name : holding.symbol,
                                detail: protectedSignedPercentage(worst.returnPercentage)
                            )
                        }

                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Koncentracija Top 3")
                                    .font(.subheadline.weight(.semibold))
                                Text("Delež treh največjih odprtih pozicij")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(protectedPercentage(snapshot.topThreeWeightPercentage))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                        }
                    }
                } else {
                    Section {
                        Label("Za razporeditev in primerjavo donosov potrebuješ vsaj eno odprto pozicijo.", systemImage: "chart.pie")
                            .foregroundStyle(.secondary)
                    }
                }

                if snapshot.stalePriceCount > 0 {
                    Section {
                        Label(
                            stalePriceMessage(snapshot.stalePriceCount),
                            systemImage: "clock.badge.exclamationmark"
                        )
                        .foregroundStyle(.orange)
                    } header: {
                        Text("Kakovost podatkov")
                    } footer: {
                        Text("Pri ročno vnesenih cenah je analitika toliko aktualna kot zadnja posodobitev cene. Cena se označi kot zastarela po \(InvestmentAnalytics.stalePriceThresholdDays) dneh.")
                    }
                }

                Section {
                    Label("Skupni donos je enostavni donos: skupni P&L deljen z bruto vrednostjo vseh nakupov. Ne gre za časovno tehtan donos (TWR) ali denarno tehtan donos (IRR).", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    Label("Analitike ni mogoče izračunati, ker investicijska zgodovina vsebuje nekonsistentne podatke.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }
        }
        .navigationTitle("Analitika portfelja")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func overviewCard(_ snapshot: InvestmentAnalyticsSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Vrednost portfelja")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(protectedMoney(snapshot.marketValue))
                        .font(.title2.bold())
                        .monospacedDigit()
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text("Skupni donos")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(protectedSignedPercentage(snapshot.totalReturnPercentage))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(amountsHidden ? Color.secondary : profitLossColor(snapshot.totalProfitLoss))
                        .monospacedDigit()
                }
            }

            Divider()

            metricGridRow(
                leftTitle: "Vloženi kapital",
                leftValue: protectedMoney(snapshot.remainingCostBasis),
                rightTitle: "Skupni P&L",
                rightValue: protectedSignedMoney(snapshot.totalProfitLoss),
                rightColor: profitLossColor(snapshot.totalProfitLoss)
            )
            metricGridRow(
                leftTitle: "Nerealizirano",
                leftValue: protectedSignedMoney(snapshot.unrealizedProfitLoss),
                leftColor: profitLossColor(snapshot.unrealizedProfitLoss),
                rightTitle: "Realizirano",
                rightValue: protectedSignedMoney(snapshot.realizedProfitLoss),
                rightColor: profitLossColor(snapshot.realizedProfitLoss)
            )
            metricGridRow(
                leftTitle: "Provizije",
                leftValue: protectedMoney(snapshot.totalFees),
                rightTitle: "Odprte pozicije",
                rightValue: "\(snapshot.openPositionCount)"
            )
        }
        .padding(.vertical, 6)
    }

    private func metricGridRow(
        leftTitle: String,
        leftValue: String,
        leftColor: Color = .primary,
        rightTitle: String,
        rightValue: String,
        rightColor: Color = .primary
    ) -> some View {
        HStack(alignment: .top, spacing: 16) {
            metricCell(title: leftTitle, value: leftValue, color: leftColor)
            metricCell(title: rightTitle, value: rightValue, color: rightColor)
        }
    }

    private func metricCell(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(amountsHidden ? Color.secondary : color)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func allocationRow(
        title: String,
        subtitle: String,
        value: Decimal,
        weight: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(protectedMoney(value))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                    Text(protectedPercentage(weight))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if !amountsHidden {
                SwiftUI.ProgressView(
                    value: max(0, min(weight, 100)),
                    total: 100
                )
                .tint(.indigo)
            }
        }
        .padding(.vertical, 3)
    }

    private func insightRow(
        systemImage: String,
        title: String,
        name: String,
        detail: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(.indigo)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(name)
                    .font(.subheadline.weight(.semibold))
            }

            Spacer()

            Text(detail)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 2)
    }

    private func openPositionsByWeight(_ snapshot: InvestmentAnalyticsSnapshot) -> [InvestmentPositionAnalytics] {
        snapshot.positions
            .filter { $0.status == .open && $0.marketValue > 0 }
            .sorted { lhs, rhs in
                if lhs.marketValue != rhs.marketValue { return lhs.marketValue > rhs.marketValue }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    private func positionCountText(_ count: Int) -> String {
        count == 1 ? "1 odprta pozicija" : "\(count) odprtih pozicij"
    }

    private func stalePriceMessage(_ count: Int) -> String {
        count == 1
            ? "1 odprta pozicija ima ceno starejšo od \(InvestmentAnalytics.stalePriceThresholdDays) dni."
            : "\(count) odprtih pozicij ima ceno starejšo od \(InvestmentAnalytics.stalePriceThresholdDays) dni."
    }

    private func protectedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: baseCurrency)
    }

    private func protectedSignedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.signedString(value, currencyCode: baseCurrency)
    }

    private func protectedPercentage(_ value: Double) -> String {
        amountsHidden ? "******" : percentage(value)
    }

    private func protectedSignedPercentage(_ value: Double?) -> String {
        guard !amountsHidden else { return "******" }
        guard let value else { return "—" }
        return signedPercentage(value)
    }

    private func percentage(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1))) + " %"
    }

    private func signedPercentage(_ value: Double) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + percentage(value)
    }

    private func profitLossColor(_ value: Decimal) -> Color {
        if value > 0 { return .green }
        if value < 0 { return .red }
        return .secondary
    }
}
