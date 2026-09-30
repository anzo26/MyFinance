import SwiftData
import SwiftUI

struct ProgressView: View {
    let onShowTransactions: (TransactionFilterRequest) -> Void

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"

    @Query private var accounts: [Account]
    @Query private var transactions: [FinanceTransaction]
    @Query(sort: \FinancialGoal.sortOrder) private var goals: [FinancialGoal]
    @Query private var investmentTransactions: [InvestmentTransaction]
    @Query private var holdings: [Holding]
    @Query private var priceSnapshots: [HoldingPriceSnapshot]
    @Query private var balanceSnapshots: [BalanceSnapshot]
    @Query private var assets: [Asset]
    @Query private var liabilities: [Liability]
    @Query private var assetValueSnapshots: [AssetValueSnapshot]
    @Query private var liabilityBalanceSnapshots: [LiabilityBalanceSnapshot]

    @State private var period: ProgressPeriod = .month
    @State private var selectedDate = Date.now
    @State private var section: ProgressSection = .overview

    private let calendar = Calendar.current

    init(onShowTransactions: @escaping (TransactionFilterRequest) -> Void = { _ in }) {
        self.onShowTransactions = onShowTransactions
    }

    var body: some View {
        let analytics = ProgressAnalytics(
            accounts: accounts,
            transactions: transactions,
            investmentTransactions: investmentTransactions,
            holdings: holdings,
            priceSnapshots: priceSnapshots,
            balanceSnapshots: balanceSnapshots,
            assets: assets,
            liabilities: liabilities,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            period: period,
            selectedDate: selectedDate,
            baseCurrency: baseCurrency,
            calendar: calendar
        )
        let insights = LocalInsightService.makeInsights(
            analytics: analytics,
            goals: goals,
            investmentTransactions: investmentTransactions
        )

        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    if accounts.isEmpty && holdings.isEmpty && assets.isEmpty && liabilities.isEmpty {
                        EmptyStateView(
                            systemImage: "chart.xyaxis.line",
                            title: "Napredek potrebuje podatke",
                            message:
                                "Dodaj račun in nekaj transakcij, da se prikažejo finančni trendi. Cilje lahko začneš uporabljati že zdaj."
                        )

                        GoalsSummaryCard(
                            goals: goals,
                            transactions: transactions,
                            investmentTransactions: investmentTransactions
                        )
                    } else {
                        periodControls(analytics: analytics)
                        sectionPicker

                        switch section {
                        case .overview:
                            LocalInsightsSummaryCard(
                                insights: insights,
                                periodTitle: analytics.periodTitle
                            )
                            GoalsSummaryCard(
                                goals: goals,
                                transactions: transactions,
                                investmentTransactions: investmentTransactions
                            )
                            ProgressNetWorthCard(
                                analytics: analytics,
                                currencyCode: baseCurrency
                            )

                        case .cashFlow:
                            ProgressCashFlowCard(
                                analytics: analytics,
                                currencyCode: baseCurrency
                            )

                        case .categories:
                            ProgressCategoriesCard(
                                analytics: analytics,
                                currencyCode: baseCurrency
                            ) { item, transactionType in
                                guard let categoryID = item.categoryID else { return }
                                onShowTransactions(
                                    TransactionFilterRequest(
                                        categoryID: categoryID,
                                        type: transactionType,
                                        startDate: analytics.periodRange.start,
                                        endDate: analytics.periodRange.end,
                                        periodTitle: analytics.periodTitle
                                    )
                                )
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 80)
            }
            .navigationTitle("Napredek")
        }
    }

    private func periodControls(analytics: ProgressAnalytics) -> some View {
        HStack(spacing: 10) {
            Menu {
                Picker("Obdobje", selection: $period) {
                    ForEach(ProgressPeriod.allCases) { item in
                        Label(item.title, systemImage: item.icon)
                            .tag(item)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: period.icon)
                        .font(.caption.weight(.semibold))

                    Text(period.title)
                        .font(.subheadline.weight(.semibold))

                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .frame(height: 38)
                .background(
                    Color.secondary.opacity(0.08),
                    in: Capsule()
                )
            }
            .buttonStyle(.plain)

            if period == .all {
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.caption)
                        .foregroundStyle(Color.teal)

                    Text("Celotno obdobje")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 38)
            } else {
                HStack(spacing: 4) {
                    Button {
                        movePeriod(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.bold))
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Prejšnje obdobje")

                    Text(analytics.periodTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)

                    Button {
                        movePeriod(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!analytics.canMoveForward)
                    .opacity(analytics.canMoveForward ? 1 : 0.28)
                    .accessibilityLabel("Naslednje obdobje")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 38)
            }
        }
    }

    private var sectionPicker: some View {
        Picker("Prikaz", selection: $section) {
            ForEach(ProgressSection.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    private func movePeriod(by value: Int) {
        switch period {
        case .month:
            if let date = calendar.date(
                byAdding: .month,
                value: value,
                to: selectedDate
            ) {
                selectedDate = min(date, Date.now)
            }

        case .year:
            if let date = calendar.date(
                byAdding: .year,
                value: value,
                to: selectedDate
            ) {
                selectedDate = min(date, Date.now)
            }

        case .all:
            break
        }
    }
}
