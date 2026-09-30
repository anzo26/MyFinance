import SwiftData
import SwiftUI

struct AccountDetailView: View {
    let account: Account

    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false
    @Query(sort: \FinanceTransaction.date, order: .reverse) private var allTransactions: [FinanceTransaction]
    @Query(sort: \InvestmentTransaction.date, order: .reverse) private var allInvestmentTransactions: [InvestmentTransaction]
    @Query(sort: \BalanceSnapshot.date, order: .reverse) private var allSnapshots: [BalanceSnapshot]

    @State private var showValueEditor = false
    @State private var showTransferEditor = false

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

    private var accountSnapshots: [BalanceSnapshot] {
        allSnapshots.filter { $0.account?.id == account.id }
    }

    private var balance: Decimal {
        FinanceCalculator.balance(
            for: account,
            transactions: allTransactions,
            investmentTransactions: allInvestmentTransactions,
            snapshots: allSnapshots
        )
    }

    var body: some View {
        List {
            Section {
                SummaryCard(
                    title: account.type == .investments ? "Trenutna vrednost" : "Trenutno stanje",
                    value: amountsHidden ? "******" : MoneyFormatter.string(balance, currencyCode: account.currencyCode),
                    subtitle: summarySubtitle,
                    systemImage: account.type.systemImage,
                    accent: account.displayColor
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            if account.type == .investments {
                investmentActionsSection
                investmentHistorySection
                transactionSection(title: "Prenosi in transakcije")
            } else {
                transactionSection(title: "Transakcije")
                legacySettlementSection
            }
        }
        .navigationTitle(account.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showValueEditor) {
            InvestmentAccountValueEditorView(account: account, currentValue: balance)
        }
        .sheet(isPresented: $showTransferEditor) {
            TransactionEditorView(initialType: .transfer)
        }
    }

    private var summarySubtitle: String {
        if account.type == .investments {
            guard let latest = accountSnapshots.first else {
                return "Začetna vrednost: \(amountsHidden ? "******" : MoneyFormatter.string(account.openingBalance, currencyCode: account.currencyCode))"
            }
            return "Posodobljeno \(latest.date.formatted(date: .abbreviated, time: .omitted))"
        }

        return amountsHidden
            ? "Začetno stanje: ******"
            : "Začetno stanje: \(MoneyFormatter.string(account.openingBalance, currencyCode: account.currencyCode))"
    }

    private var investmentActionsSection: some View {
        Section {
            HStack(spacing: 12) {
                Button {
                    showTransferEditor = true
                } label: {
                    Label("Prenesi sredstva", systemImage: "arrow.left.arrow.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    showValueEditor = true
                } label: {
                    Label("Posodobi vrednost", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 4)
        } footer: {
            Text("Vrednost prepiši iz brokerske aplikacije. Posodobitev vrednosti ni prihodek ali odhodek. Prenos med lastnimi računi prav tako ne vpliva na cash-flow.")
        }
    }

    private var investmentHistorySection: some View {
        Section {
            if accountSnapshots.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Še ni posodobitev vrednosti")
                        .font(.body.weight(.medium))
                    Text("Ko naslednjič preveriš brokerja, vpiši samo skupno vrednost investicijskega računa.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else {
                ForEach(accountSnapshots.prefix(8)) { snapshot in
                    HStack {
                        Text(snapshot.date.formatted(date: .abbreviated, time: .omitted))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(amountsHidden ? "******" : MoneyFormatter.string(snapshot.balance, currencyCode: account.currencyCode))
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                }
            }
        } header: {
            Text("Zgodovina vrednosti")
        }
    }

    @ViewBuilder
    private func transactionSection(title: String) -> some View {
        Section {
            if accountTransactions.isEmpty {
                Text(account.type == .investments
                    ? "Na tem računu še ni prenosov."
                    : "Na tem računu še ni običajnih transakcij.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(accountTransactions) { transaction in
                    TransactionRow(transaction: transaction, contextAccount: account)
                }
            }
        } header: {
            Text(title)
        }
    }

    @ViewBuilder
    private var legacySettlementSection: some View {
        if !investmentSettlements.isEmpty {
            Section {
                ForEach(investmentSettlements) { transaction in
                    settlementRow(transaction)
                }
            } header: {
                Text("Investicijske poravnave")
            } footer: {
                Text("Stari investicijski dogodki so ohranjeni zaradi zgodovinske združljivosti.")
            }
        }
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

private struct InvestmentAccountValueEditorView: View {
    let account: Account

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var snapshots: [BalanceSnapshot]

    @State private var value: Decimal
    @State private var date = Date.now
    @State private var showAdvancedOptions = false
    @State private var errorMessage: String?

    init(account: Account, currentValue: Decimal) {
        self.account = account
        _value = State(initialValue: max(currentValue, 0))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("0,00", value: $value, format: .number)
                        .keyboardType(.decimalPad)
                    LabeledContent("Valuta", value: account.currencyCode)
                } header: {
                    Text("Skupna vrednost")
                } footer: {
                    Text("Prepiši samo trenutno skupno vrednost, ki jo vidiš pri brokerju.")
                }

                Section {
                    DisclosureGroup("Dodatne možnosti", isExpanded: $showAdvancedOptions) {
                        DatePicker(
                            "Vrednost na dan",
                            selection: $date,
                            in: Calendar.current.startOfDay(for: account.createdAt)...Date.now,
                            displayedComponents: .date
                        )
                    }
                }
            }
            .navigationTitle("Posodobi vrednost")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") { save() }
                        .disabled(value < 0)
                }
            }
            .alert(
                "Vrednosti ni mogoče shraniti",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("V redu", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func save() {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start)?.addingTimeInterval(-1) ?? date
        let effectiveDate = min(end, Date.now)

        if let existing = snapshots.first(where: {
            $0.account?.id == account.id && calendar.isDate($0.date, inSameDayAs: effectiveDate)
        }) {
            existing.balance = value
            existing.date = effectiveDate
        } else {
            modelContext.insert(
                BalanceSnapshot(
                    account: account,
                    date: effectiveDate,
                    balance: value
                )
            )
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            errorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }
}
