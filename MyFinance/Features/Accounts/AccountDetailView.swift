import SwiftUI
import SwiftData

struct AccountDetailView: View {
    let account: Account
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false
    @Query(sort: \FinanceTransaction.date, order: .reverse) private var allTransactions: [FinanceTransaction]

    private var accountTransactions: [FinanceTransaction] {
        allTransactions.filter {
            $0.account?.id == account.id || $0.transferAccount?.id == account.id
        }
    }

    private var balance: Decimal {
        FinanceCalculator.balance(for: account, transactions: allTransactions)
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
                    Text("Na tem računu še ni transakcij.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(accountTransactions) { transaction in
                        TransactionRow(transaction: transaction, contextAccount: account)
                    }
                }
            }
        }
        .navigationTitle(account.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
