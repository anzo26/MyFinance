import SwiftUI
import SwiftData

struct AccountListView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.defaultTransactionAccountID) private var defaultTransactionAccountID = ""
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Account.sortOrder), SortDescriptor(\Account.createdAt)])
    private var accounts: [Account]
    @Query private var transactions: [FinanceTransaction]
    @Query private var snapshots: [BalanceSnapshot]
    @Query private var recurringTransactions: [RecurringTransaction]
    @Query private var goals: [FinancialGoal]
    @Query private var holdings: [Holding]
    @Query private var investmentTransactions: [InvestmentTransaction]

    @State private var showEditor = false
    @State private var editingAccount: Account?
    @State private var accountPendingDeletion: Account?
    @State private var blockedDeletionMessage = ""
    @State private var showDeleteConfirmation = false
    @State private var showDeleteBlockedAlert = false
    @State private var persistenceErrorMessage: String?
    @State private var showArchivedAccounts = false

    private var visibleAccounts: [Account] {
        accounts.filter { !$0.isArchived }
    }

    private var archivedAccounts: [Account] {
        accounts.filter { $0.isArchived }
    }

    private var activeAccountsTotal: Decimal {
        visibleAccounts.reduce(Decimal.zero) { partial, account in
            partial + FinanceCalculator.balance(
                for: account,
                transactions: transactions,
                investmentTransactions: investmentTransactions,
                snapshots: snapshots
            )
        }
    }

    var body: some View {
        List {
            if !visibleAccounts.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Skupno stanje", systemImage: "wallet.bifold.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Text(amountsHidden ? "******" : MoneyFormatter.string(activeAccountsTotal, currencyCode: baseCurrency))
                            .font(.title2.weight(.bold))
                            .monospacedDigit()
                    }
                    .padding(.vertical, 7)
                }
            }

            if visibleAccounts.isEmpty {
                EmptyStateView(
                    systemImage: "wallet.bifold",
                    title: archivedAccounts.isEmpty ? "Še nimaš računa" : "Ni aktivnih računov",
                    message: archivedAccounts.isEmpty
                        ? "Dodaj TRR, varčevanje, gotovino ali drug račun."
                        : "Vsi računi so arhivirani. Spodaj lahko račun ponovno aktiviraš."
                )
                .listRowSeparator(.hidden)
            } else {
                ForEach(visibleAccounts) { account in
                    NavigationLink {
                        AccountDetailView(account: account)
                    } label: {
                        AccountRow(
                            account: account,
                            transactions: transactions,
                            investmentTransactions: investmentTransactions,
                            snapshots: snapshots
                        )
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Arhiviraj") {
                            archive(account)
                        }
                        .tint(.orange)

                        Button("Izbriši", role: .destructive) {
                            requestDeletion(of: account)
                        }

                        Button("Uredi") {
                            editingAccount = account
                        }
                    }
                }
            }

            if !archivedAccounts.isEmpty {
                Section {
                    Button {
                        withAnimation {
                            showArchivedAccounts.toggle()
                        }
                    } label: {
                        HStack {
                            Label("Arhivirani računi", systemImage: "archivebox")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(archivedAccounts.count)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Image(systemName: showArchivedAccounts ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)

                    if showArchivedAccounts {
                        ForEach(archivedAccounts) { account in
                            NavigationLink {
                                AccountDetailView(account: account)
                            } label: {
                                AccountRow(
                                    account: account,
                                    transactions: transactions,
                                    investmentTransactions: investmentTransactions,
                                    snapshots: snapshots
                                )
                                .opacity(0.7)
                            }
                            .swipeActions(edge: .trailing) {
                                Button("Aktiviraj") {
                                    reactivate(account)
                                }
                                .tint(.green)

                                Button("Izbriši", role: .destructive) {
                                    requestDeletion(of: account)
                                }

                                Button("Uredi") {
                                    editingAccount = account
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Računi")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showEditor = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj račun")
            }
        }
        .sheet(isPresented: $showEditor) {
            AccountEditorView()
        }
        .sheet(item: $editingAccount) { account in
            AccountEditorView(account: account)
        }
        .alert("Izbriši račun?", isPresented: $showDeleteConfirmation) {
            Button("Prekliči", role: .cancel) {
                accountPendingDeletion = nil
            }
            Button("Izbriši", role: .destructive) {
                deletePendingAccount()
            }
        } message: {
            Text("Prazen račun bo trajno izbrisan. Tega dejanja ni mogoče razveljaviti.")
        }
        .alert("Računa ni mogoče izbrisati", isPresented: $showDeleteBlockedAlert) {
            Button("V redu", role: .cancel) { }
        } message: {
            Text(blockedDeletionMessage)
        }
        .alert(
            "Spremembe ni mogoče shraniti",
            isPresented: Binding(
                get: { persistenceErrorMessage != nil },
                set: { if !$0 { persistenceErrorMessage = nil } }
            )
        ) {
            Button("V redu", role: .cancel) { persistenceErrorMessage = nil }
        } message: {
            Text(persistenceErrorMessage ?? "")
        }
    }

    private func archive(_ account: Account) {
        account.isArchived = true
        do {
            try modelContext.save()
            clearDefaultAccountIfNeeded(id: account.id)
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Arhiviranje ni uspelo: \(error.localizedDescription)"
        }
    }

    private func reactivate(_ account: Account) {
        account.isArchived = false
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Ponovna aktivacija ni uspela: \(error.localizedDescription)"
        }
    }

    private func requestDeletion(of account: Account) {
        let dependencies = DataIntegrityService.dependencies(
            for: account,
            transactions: transactions,
            snapshots: snapshots,
            recurringTransactions: recurringTransactions,
            goals: goals,
            holdings: holdings,
            investmentTransactions: investmentTransactions
        )

        guard !dependencies.hasDependencies else {
            blockedDeletionMessage = deletionBlockedMessage(
                accountName: account.name,
                dependencies: dependencies
            )
            showDeleteBlockedAlert = true
            return
        }

        accountPendingDeletion = account
        showDeleteConfirmation = true
    }

    private func deletionBlockedMessage(
        accountName: String,
        dependencies: AccountDependencySummary
    ) -> String {
        var reasons: [String] = []

        if dependencies.transactionCount > 0 {
            reasons.append("transakcije")
        }
        if dependencies.snapshotCount > 0 {
            reasons.append("posnetke stanja")
        }
        if dependencies.recurringTransactionCount > 0 {
            reasons.append("ponavljajoče transakcije")
        }
        if dependencies.goalCount > 0 {
            reasons.append("finančne cilje")
        }
        if dependencies.holdingCount > 0 {
            reasons.append("investicijske pozicije")
        }
        if dependencies.investmentTransactionCount > 0 {
            reasons.append("investicijske poravnave")
        }

        let reasonText = reasons.joined(separator: ", ")
        return "Račun \"\(accountName)\" vsebuje povezane podatke (\(reasonText)). Arhiviraj ga, da ohraniš pravilno finančno zgodovino in povezave."
    }

    private func deletePendingAccount() {
        guard let account = accountPendingDeletion else { return }

        let accountID = account.id
        modelContext.delete(account)
        do {
            try modelContext.save()
            clearDefaultAccountIfNeeded(id: accountID)
            accountPendingDeletion = nil
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Brisanje ni uspelo: \(error.localizedDescription)"
            accountPendingDeletion = nil
        }
    }

    private func clearDefaultAccountIfNeeded(id accountID: UUID) {
        if defaultTransactionAccountID == accountID.uuidString {
            defaultTransactionAccountID = ""
        }
    }
}

struct AccountRow: View {
    let account: Account
    let transactions: [FinanceTransaction]
    let investmentTransactions: [InvestmentTransaction]
    let snapshots: [BalanceSnapshot]
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    init(
        account: Account,
        transactions: [FinanceTransaction],
        investmentTransactions: [InvestmentTransaction] = [],
        snapshots: [BalanceSnapshot] = []
    ) {
        self.account = account
        self.transactions = transactions
        self.investmentTransactions = investmentTransactions
        self.snapshots = snapshots
    }

    var body: some View {
        HStack(spacing: 12) {
            AccountIconBadge(
                account: account,
                size: 38,
                cornerRadius: 11,
                font: .headline
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(account.name)
                    .font(.body.weight(.medium))
                Text(account.type.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(amountsHidden ? "******" : MoneyFormatter.string(
                FinanceCalculator.balance(
                    for: account,
                    transactions: transactions,
                    investmentTransactions: investmentTransactions,
                    snapshots: snapshots
                ),
                currencyCode: account.currencyCode
            ))
            .font(.body.weight(.semibold))
        }
        .padding(.vertical, 4)
    }
}
