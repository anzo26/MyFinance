import Charts
import SwiftData
import SwiftUI

struct PortfolioHistoryView: View {
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var holdings: [Holding]
    @Query(sort: \InvestmentTransaction.date)
    private var investmentTransactions: [InvestmentTransaction]
    @Query(sort: \HoldingPriceSnapshot.date)
    private var priceSnapshots: [HoldingPriceSnapshot]

    @State private var period: InvestmentHistoryPeriod = .threeMonths

    private var history: [InvestmentHistoryPoint] {
        (try? InvestmentHistory.history(
            holdings: holdings,
            transactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            period: period
        )) ?? []
    }

    private var currentSnapshot: InvestmentHistoricalPortfolioSnapshot? {
        try? InvestmentHistory.portfolioSnapshot(
            holdings: holdings,
            transactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            asOf: .now
        )
    }

    private var completeHistory: [InvestmentHistoryPoint] {
        history.filter { $0.marketValue != nil }
    }

    private var firstCompletePoint: InvestmentHistoryPoint? {
        completeHistory.first
    }

    private var lastCompletePoint: InvestmentHistoryPoint? {
        completeHistory.last
    }

    private var displayedValueChange: Decimal? {
        guard let first = firstCompletePoint?.marketValue,
              let last = lastCompletePoint?.marketValue else { return nil }
        return last - first
    }

    private var incompletePointCount: Int {
        history.filter { !$0.isComplete }.count
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Vrednost portfelja")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(protectedMoney(currentSnapshot?.marketValue ?? 0))
                                .font(.title2.bold())
                                .monospacedDigit()
                        }

                        Spacer()

                        if let displayedValueChange {
                            VStack(alignment: .trailing, spacing: 3) {
                                Text("Sprememba grafa")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(protectedSignedMoney(displayedValueChange))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(
                                        amountsHidden
                                            ? Color.secondary
                                            : (displayedValueChange >= 0 ? Color.green : Color.red)
                                    )
                                    .monospacedDigit()
                            }
                        }
                    }

                    Picker("Obdobje", selection: $period) {
                        ForEach(InvestmentHistoryPeriod.allCases) { item in
                            Text(item.shortTitle).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if amountsHidden {
                        privacyChartPlaceholder
                    } else if completeHistory.count > 1 {
                        Chart {
                            ForEach(completeHistory) { point in
                                if let marketValue = point.marketValue {
                                    AreaMark(
                                        x: .value("Datum", point.date),
                                        y: .value("Vrednost", marketValue.doubleValue)
                                    )
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [Color.teal.opacity(0.22), Color.teal.opacity(0.02)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )

                                    LineMark(
                                        x: .value("Datum", point.date),
                                        y: .value("Vrednost", marketValue.doubleValue)
                                    )
                                    .foregroundStyle(.teal)
                                    .lineStyle(StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                                }

                                LineMark(
                                    x: .value("Datum", point.date),
                                    y: .value("Vloženi kapital", point.remainingCostBasis.doubleValue)
                                )
                                .foregroundStyle(.secondary)
                                .lineStyle(StrokeStyle(lineWidth: 1.7, dash: [5, 4]))
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 5))
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .frame(height: 235)
                    } else {
                        Text("Za zgodovinski graf potrebuješ več kot eno časovno točko portfelja.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 150, alignment: .center)
                    }

                    HStack(spacing: 16) {
                        legendItem(title: "Vrednost", systemImage: "chart.line.uptrend.xyaxis", color: .teal)
                        legendItem(title: "Vloženi kapital", systemImage: "minus", color: .secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            if let currentSnapshot {
                Section("Danes") {
                    metricRow("Tržna vrednost", value: protectedMoney(currentSnapshot.marketValue))
                    metricRow("Vloženi kapital", value: protectedMoney(currentSnapshot.remainingCostBasis))
                    metricRow(
                        "Skupni P&L",
                        value: protectedSignedMoney(currentSnapshot.totalProfitLoss),
                        color: profitLossColor(currentSnapshot.totalProfitLoss)
                    )
                    metricRow("Odprte pozicije", value: "\(currentSnapshot.openPositionCount)")
                }

                Section {
                    if currentSnapshot.transactionFallbackCount > 0 {
                        Label(
                            fallbackMessage(currentSnapshot.transactionFallbackCount),
                            systemImage: "arrow.triangle.branch"
                        )
                        .font(.subheadline)
                    } else {
                        Label("Vse odprte pozicije uporabljajo shranjeno cenitev; nobena trenutno ne potrebuje fallbacka na ceno posla.", systemImage: "checkmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    if incompletePointCount > 0 {
                        Label(
                            "\(incompletePointCount) časovnih točk ni prikazanih zaradi manjkajoče zgodovinske cene.",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                    }
                } header: {
                    Text("Kakovost zgodovine")
                } footer: {
                    Text("Pred prvo ročno cenitvijo My Finance uporabi zadnjo ceno dejanskega nakupa ali prodaje. S tem ne ugiba tržne cene, ampak uporablja zadnjo znano opazovano ceno.")
                }
            }

            Section {
                Label(
                    "Sprememba vrednosti na grafu vključuje tudi nakupe in prodaje. Zato ni enaka časovno tehtanemu donosu (TWR). Črtkana linija prikazuje preostali cost basis odprtih pozicij.",
                    systemImage: "info.circle"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Zgodovina portfelja")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var privacyChartPlaceholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "eye.slash")
                .font(.title3)
            Text("Zgodovinski graf je skrit")
                .font(.subheadline.weight(.semibold))
            Text("Prikaži zneske, da se prikaže tudi oblika portfelja skozi čas.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 170)
    }

    private func metricRow(_ title: String, value: String, color: Color = .primary) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(amountsHidden ? Color.secondary : color)
                .monospacedDigit()
        }
    }

    private func legendItem(title: String, systemImage: String, color: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption)
            .foregroundStyle(color)
    }

    private func fallbackMessage(_ count: Int) -> String {
        count == 1
            ? "1 odprta pozicija trenutno uporablja ceno zadnjega posla kot zgodovinski fallback."
            : "\(count) odprtih pozicij trenutno uporablja ceno zadnjega posla kot zgodovinski fallback."
    }

    private func protectedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: baseCurrency)
    }

    private func protectedSignedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.signedString(value, currencyCode: baseCurrency)
    }

    private func profitLossColor(_ value: Decimal) -> Color {
        if value > 0 { return .green }
        if value < 0 { return .red }
        return .secondary
    }
}
