import SwiftData
import SwiftUI

struct AccountDetailView: View {
    let account: Account
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false
    @Query(sort: \FinanceTransaction.date, order: .reverse) private var allTransactions: [FinanceTransaction]
    @Query(sort: \InvestmentTransaction.date, order: .reverse) private var allInvestmentTransactions: [InvestmentTransaction]

    private var accountTransactions: [FinanceTransaction] {
        allTransactions.filter {
            $0.account?.id == account.id || $0.transferAccount?.id == account.id
        }
    }

    private var investmentSettlements: [InvestmentTransaction] {
        allInvestmentTransactions.filter {
            $0.account?.id == account.id && $0.settlementMode == .cashAccount
        }
    }

    private var balance: Decimal {
        FinanceCalculator.balance(
            for: account,
            transactions: allTransactions,
            investmentTransactions: allInvestmentTransactions
        )
    }

    var body: some View {
        List {
            Section {
                SummaryCard(
                    title: "Trenutno stanje",
                    value: amountsHidden ? "******" : MoneyFormatter.string(balance, currencyCode: account.currencyCode),
                    subtitle: amountsHidden
                        ? "Začetno stanje: ******"
                        : "Začetno stanje: \(MoneyFormatter.string(account.openingBalance, currencyCode: account.currencyCode))",
                    systemImage: account.type.systemImage,
                    accent: account.displayColor
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            Section("Transakcije") {
                if accountTransactions.isEmpty {
                    Text("Na tem računu še ni običajnih transakcij.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(accountTransactions) { transaction in
                        TransactionRow(transaction: transaction, contextAccount: account)
                    }
                }
            }

            if account.type == .investments || !investmentSettlements.isEmpty {
                Section {
                    if investmentSettlements.isEmpty {
                        Text("Na tem računu še ni poravnanih investicijskih nakupov ali prodaj.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(investmentSettlements) { transaction in
                            if let holding = transaction.holding {
                                NavigationLink {
                                    HoldingDetailView(holding: holding)
                                } label: {
                                    settlementRow(transaction)
                                }
                            } else {
                                settlementRow(transaction)
                            }
                        }
                    }
                } header: {
                    Text("Investicijske poravnave")
                } footer: {
                    Text("Nakupi zmanjšajo cash stanje, prodaje ga povečajo. Ti dogodki niso prihodki ali odhodki in zato ne vplivajo na cash-flow analitiko.")
                }
            }
        }
        .navigationTitle(account.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func settlementRow(_ transaction: InvestmentTransaction) -> some View {
        HStack(spacing: 12) {
            Image(systemName: transaction.type.systemImage)
                .foregroundStyle(transaction.type == .buy ? Color.orange : Color.green)
                .frame(width: 34, height: 34)
                .background(
                    (transaction.type == .buy ? Color.orange : Color.green).opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.holding?.symbol.isEmpty == false
                    ? transaction.holding?.symbol ?? transaction.type.title
                    : transaction.holding?.name ?? transaction.type.title)
                    .font(.body.weight(.medium))
                Text("\(transaction.type.title) · \(transaction.date.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Text(amountsHidden ? "******" : MoneyFormatter.signedString(
                transaction.accountCashImpact,
                currencyCode: account.currencyCode
            ))
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(transaction.accountCashImpact < 0 ? Color.orange : Color.green)
            .monospacedDigit()
        }
        .padding(.vertical, 3)
    }
}
