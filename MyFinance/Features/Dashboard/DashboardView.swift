import SwiftUI
import SwiftData

struct DashboardView: View {
    let onShowAllTransactions: () -> Void
    let onAddTransaction: () -> Void

    init(
        onShowAllTransactions: @escaping () -> Void = {},
        onAddTransaction: @escaping () -> Void = {}
    ) {
        self.onShowAllTransactions = onShowAllTransactions
        self.onAddTransaction = onAddTransaction
    }

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Account.sortOrder), SortDescriptor(\Account.createdAt)])
    private var accounts: [Account]
    @Query(sort: \FinanceTransaction.date, order: .reverse)
    private var transactions: [FinanceTransaction]
    @Query private var assets: [Asset]
    @Query private var liabilities: [Liability]
    @Query private var holdings: [Holding]
    @Query private var investmentTransactions: [InvestmentTransaction]
    @Query private var priceSnapshots: [HoldingPriceSnapshot]
    @Query private var balanceSnapshots: [BalanceSnapshot]
    @Query private var assetValueSnapshots: [AssetValueSnapshot]
    @Query private var liabilityBalanceSnapshots: [LiabilityBalanceSnapshot]

    private var activeAccounts: [Account] {
        accounts.filter { !$0.isArchived }
    }

    private var hasFinancialData: Bool {
        !accounts.isEmpty || !assets.isEmpty || !liabilities.isEmpty || !holdings.isEmpty
    }

    private var wealthSummary: WealthSummary {
        WealthCalculator.summary(
            accounts: accounts,
            transactions: transactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            balanceSnapshots: balanceSnapshots
        )
    }

    private var currentNetWorth: Decimal {
        wealthSummary.netWorth
    }

    private var monthValues: (income: Decimal, expenses: Decimal) {
        let calendar = Calendar.current
        let start = calendar.startOfMonth(for: .now)
        return FinanceCalculator.incomeAndExpenses(
            transactions: transactions,
            from: start,
            to: .now
        )
    }

    private var monthNetWorthChange: Decimal {
        let calendar = Calendar.current
        let start = calendar.startOfMonth(for: .now)
        let currentValue = WealthHistory.netWorth(
            accounts: accounts,
            financeTransactions: transactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            balanceSnapshots: balanceSnapshots,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            asOf: .now,
            calendar: calendar
        )
        let previousValue = WealthHistory.netWorth(
            accounts: accounts,
            financeTransactions: transactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            priceSnapshots: priceSnapshots,
            balanceSnapshots: balanceSnapshots,
            assetValueSnapshots: assetValueSnapshots,
            liabilityBalanceSnapshots: liabilityBalanceSnapshots,
            asOf: start.addingTimeInterval(-1),
            calendar: calendar
        )
        return currentValue - previousValue
    }

    private func protectedAmount(_ value: String) -> String {
        amountsHidden ? "******" : value
    }

    private var monthDifference: Decimal {
        monthValues.income - monthValues.expenses
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    if !hasFinancialData {
                        EmptyStateView(
                            systemImage: "wallet.bifold",
                            title: "Začni z računom",
                            message: "Dodaj svoj prvi račun in začetno stanje. Nato lahko vneseš transakcije in spremljaš napredek."
                        )

                        NavigationLink {
                            AccountListView()
                        } label: {
                            Label("Dodaj račun", systemImage: "plus")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        NavigationLink {
                            WealthView()
                        } label: {
                            SummaryCard(
                                title: "Neto premoženje",
                                value: protectedAmount(MoneyFormatter.string(currentNetWorth, currencyCode: baseCurrency)),
                                subtitle: amountsHidden
                                    ? "Sprememba ta mesec: ******"
                                    : "Sprememba ta mesec: \(MoneyFormatter.signedString(monthNetWorthChange, currencyCode: baseCurrency))",
                                systemImage: "chart.line.uptrend.xyaxis",
                                accent: .teal
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Odpre sestavo neto premoženja")

                        MonthlyOverviewCard(
                            income: monthValues.income,
                            expenses: monthValues.expenses,
                            difference: monthDifference,
                            currencyCode: baseCurrency,
                            amountsHidden: amountsHidden
                        )

                        sectionHeader("Računi") {
                            NavigationLink("Prikaži vse") { AccountListView() }
                                .font(.subheadline.weight(.semibold))
                        }

                        if activeAccounts.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Ni aktivnih računov", systemImage: "wallet.bifold")
                                    .font(.subheadline.weight(.semibold))
                                Text("Premoženje lahko vodiš tudi brez aktivnega računa, za transakcije pa dodaj ali ponovno aktiviraj račun.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(activeAccounts.prefix(4).enumerated()), id: \.element.id) { index, account in
                                    NavigationLink {
                                        AccountDetailView(account: account)
                                    } label: {
                                        AccountRow(
                                            account: account,
                                            transactions: transactions,
                                            investmentTransactions: investmentTransactions,
                                            snapshots: balanceSnapshots
                                        )
                                            .padding(.horizontal)
                                            .padding(.vertical, 8)
                                    }
                                    .buttonStyle(.plain)

                                    if index < min(activeAccounts.count, 4) - 1 {
                                        Divider().padding(.leading, 62)
                                    }
                                }
                            }
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }

                        sectionHeader("Zadnje transakcije") {
                            if !transactions.isEmpty {
                                Button("Prikaži vse") {
                                    onShowAllTransactions()
                                }
                                .font(.subheadline.weight(.semibold))
                            }
                        }

                        if transactions.isEmpty {
                            VStack(spacing: 0) {
                                EmptyStateView(
                                    systemImage: "arrow.left.arrow.right",
                                    title: "Še ni transakcij",
                                    message: activeAccounts.isEmpty
                                        ? "Dodaj aktivni račun, nato vnesi prvi prihodek ali odhodek."
                                        : "Dodaj prvi prihodek ali odhodek in začni spremljati svoj mesec."
                                )

                                if !activeAccounts.isEmpty {
                                    Button {
                                        onAddTransaction()
                                    } label: {
                                        Label("Dodaj transakcijo", systemImage: "plus")
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .padding(.horizontal)
                                    .padding(.bottom, 18)
                                }
                            }
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(transactions.prefix(5).enumerated()), id: \.element.id) { index, transaction in
                                    TransactionRow(transaction: transaction)
                                        .padding(.horizontal)
                                        .padding(.vertical, 8)
                                    if index < min(transactions.count, 5) - 1 {
                                        Divider().padding(.leading, 62)
                                    }
                                }
                            }
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                }
                .padding()
                .padding(.bottom, 80)
            }
            .navigationTitle("Pregled")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        amountsHidden.toggle()
                    } label: {
                        Image(systemName: amountsHidden ? "eye.slash" : "eye")
                    }
                    .accessibilityLabel(amountsHidden ? "Prikaži zneske" : "Skrij zneske")
                }
            }
        }
    }

    @ViewBuilder
    private func sectionHeader<Trailing: View>(_ title: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack {
            Text(title)
                .font(.title3.bold())
            Spacer()
            trailing()
        }
    }
}
private struct MonthlyOverviewCard: View {
    let income: Decimal
    let expenses: Decimal
    let difference: Decimal
    let currencyCode: String
    let amountsHidden: Bool

    private func amount(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: currencyCode)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ta mesec")
                        .font(.headline)
                    Text("Prihodki, odhodki in razlika")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "calendar")
                    .foregroundStyle(.tint)
            }

            HStack(spacing: 12) {
                MonthlyMetric(
                    title: "Prihodki",
                    value: amount(income),
                    color: .green
                )
                MonthlyMetric(
                    title: "Odhodki",
                    value: amount(expenses),
                    color: .red
                )
            }

            Divider()

            HStack {
                Text("Razlika")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                Spacer()

                Text(amountsHidden ? "******" : MoneyFormatter.signedString(difference, currencyCode: currencyCode))
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(amountsHidden ? Color.primary : (difference < 0 ? Color.red : Color.green))
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct MonthlyMetric: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
