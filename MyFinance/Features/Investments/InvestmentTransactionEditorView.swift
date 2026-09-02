import Foundation
import SwiftData
import SwiftUI

struct InvestmentTransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Account.sortOrder), SortDescriptor(\Account.createdAt)])
    private var accounts: [Account]
    @Query private var financeTransactions: [FinanceTransaction]
    @Query private var allTransactions: [InvestmentTransaction]

    let holding: Holding
    let transaction: InvestmentTransaction?

    @State private var type: InvestmentTransactionType
    @State private var quantity: Decimal
    @State private var pricePerUnit: Decimal
    @State private var fee: Decimal
    @State private var date: Date
    @State private var note: String
    @State private var settlementMode: InvestmentSettlementMode
    @State private var selectedAccountID: UUID?
    @State private var saveErrorMessage: String?
    @State private var showFundingTransfer = false

    init(
        holding: Holding,
        transaction: InvestmentTransaction? = nil,
        initialType: InvestmentTransactionType = .buy
    ) {
        self.holding = holding
        self.transaction = transaction

        let defaultAccount = holding.account.flatMap { $0.isArchived ? nil : $0 }
        let initialSettlementMode: InvestmentSettlementMode
        let initialAccountID: UUID?
        if let transaction {
            initialSettlementMode = transaction.settlementMode
            initialAccountID = transaction.account?.id
        } else if let defaultAccount {
            initialSettlementMode = .cashAccount
            initialAccountID = defaultAccount.id
        } else {
            initialSettlementMode = .external
            initialAccountID = nil
        }

        _type = State(initialValue: transaction?.type ?? initialType)
        _quantity = State(initialValue: transaction?.quantity ?? 0)
        _pricePerUnit = State(initialValue: transaction?.pricePerUnit ?? holding.currentPrice)
        _fee = State(initialValue: transaction?.fee ?? 0)
        _date = State(initialValue: transaction?.date ?? .now)
        _note = State(initialValue: transaction?.note ?? "")
        _settlementMode = State(initialValue: initialSettlementMode)
        _selectedAccountID = State(initialValue: initialAccountID)
    }

    private var investmentAccounts: [Account] {
        accounts.filter { account in
            guard account.type == .investments else { return false }
            return !account.isArchived || account.id == transaction?.account?.id
        }
    }

    private var selectedAccount: Account? {
        guard let selectedAccountID else { return nil }
        return investmentAccounts.first { $0.id == selectedAccountID }
    }

    private var availableQuantity: Decimal {
        InvestmentCalculator.availableQuantity(
            for: holding,
            transactions: allTransactions,
            before: transaction,
            onOrBefore: date
        )
    }

    private var grossAmount: Decimal {
        quantity * pricePerUnit
    }

    private var cashAmount: Decimal {
        switch type {
        case .buy: return grossAmount + fee
        case .sell: return grossAmount - fee
        }
    }

    private var availableCash: Decimal? {
        guard settlementMode == .cashAccount, let selectedAccount else { return nil }
        return FinanceCalculator.balance(
            for: selectedAccount,
            transactions: financeTransactions,
            investmentTransactions: allTransactions,
            upTo: date,
            excludingInvestmentTransactionID: transaction?.id
        )
    }

    private var projectedCash: Decimal? {
        guard let availableCash else { return nil }
        switch type {
        case .buy: return availableCash - cashAmount
        case .sell: return availableCash + cashAmount
        }
    }

    private var cashShortfall: Decimal {
        guard type == .buy, let availableCash else { return 0 }
        return max(cashAmount - availableCash, 0)
    }

    private var settlesThroughAccount: Binding<Bool> {
        Binding(
            get: { settlementMode == .cashAccount },
            set: { enabled in
                settlementMode = enabled ? .cashAccount : .external
                if enabled, selectedAccountID == nil {
                    selectedAccountID = preferredSettlementAccount?.id
                }
                if !enabled { selectedAccountID = nil }
            }
        )
    }

    private var preferredSettlementAccount: Account? {
        if let holdingAccount = holding.account,
           !holdingAccount.isArchived,
           holdingAccount.type == .investments {
            return holdingAccount
        }
        return investmentAccounts.first { !$0.isArchived }
    }

    private var selectedSettlementAccountIsUsable: Bool {
        guard let selectedAccount else { return false }
        if !selectedAccount.isArchived { return true }
        return transaction?.account?.id == selectedAccount.id
            && transaction?.settlementMode == .cashAccount
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Vrsta", selection: $type) {
                        ForEach(InvestmentTransactionType.allCases) { transactionType in
                            Text(transactionType.title)
                                .tag(transactionType)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    TextField("Količina", value: $quantity, format: .number)
                        .keyboardType(.decimalPad)

                    TextField("Cena na enoto", value: $pricePerUnit, format: .number)
                        .keyboardType(.decimalPad)

                    TextField("Strošek / provizija", value: $fee, format: .number)
                        .keyboardType(.decimalPad)

                    LabeledContent("Valuta", value: holding.currencyCode)
                    DatePicker(
                        "Datum",
                        selection: $date,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } header: {
                    Text(type == .buy ? "Nakup" : "Prodaja")
                } footer: {
                    if type == .sell {
                        Text("Na izbrani datum je pred to transakcijo na voljo \(quantityString(availableQuantity)) enot. Aplikacija ne dovoli prodaje večje količine, kot je bila takrat v lasti.")
                    }
                }

                Section {
                    LabeledContent(type == .buy ? "Skupni strošek" : "Neto izkupiček") {
                        Text(amountsHidden ? "******" : MoneyFormatter.string(cashAmount, currencyCode: holding.currencyCode))
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                }

                Section {
                    Toggle("Posodobi stanje investicijskega računa", isOn: settlesThroughAccount)

                    if settlementMode == .cashAccount {
                        if investmentAccounts.isEmpty {
                            Label("Ni aktivnega investicijskega računa.", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            NavigationLink("Upravljaj račune") {
                                AccountListView()
                            }
                        } else {
                            Picker("Račun", selection: $selectedAccountID) {
                                Text("Izberi račun")
                                    .tag(nil as UUID?)
                                ForEach(investmentAccounts) { account in
                                    Text(account.isArchived ? "\(account.name) · arhiviran" : account.name)
                                        .tag(account.id as UUID?)
                                }
                            }

                            if let selectedAccount, let availableCash {
                                LabeledContent("Razpoložljivo") {
                                    Text(amountsHidden ? "******" : MoneyFormatter.string(availableCash, currencyCode: selectedAccount.currencyCode))
                                        .monospacedDigit()
                                }

                                if let projectedCash {
                                    LabeledContent(type == .buy ? "Po nakupu" : "Po prodaji") {
                                        Text(amountsHidden ? "******" : MoneyFormatter.string(projectedCash, currencyCode: selectedAccount.currencyCode))
                                            .fontWeight(.semibold)
                                            .foregroundStyle(projectedCash < 0 ? Color.red : Color.primary)
                                            .monospacedDigit()
                                    }
                                }

                                if date < Calendar.current.startOfDay(for: selectedAccount.createdAt) {
                                    Label("Datum je pred začetkom izbranega računa.", systemImage: "calendar.badge.exclamationmark")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                } else if cashShortfall > 0 {
                                    Label(
                                        amountsHidden
                                            ? "Na računu ni dovolj sredstev."
                                            : "Manjka \(MoneyFormatter.string(cashShortfall, currencyCode: selectedAccount.currencyCode)).",
                                        systemImage: "exclamationmark.triangle.fill"
                                    )
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.red)

                                    Button {
                                        showFundingTransfer = true
                                    } label: {
                                        Label("Prenesi sredstva na \(selectedAccount.name)", systemImage: "arrow.left.arrow.right")
                                    }
                                }
                            }
                        }
                    }
                } header: {
                    Text("Poravnava")
                } footer: {
                    if settlementMode == .cashAccount {
                        Text("Nakup zmanjša cash na izbranem investicijskem računu, prodaja ga poveča. Nakup in prodaja se ne štejeta med prihodke ali odhodke.")
                    } else {
                        Text("Uporabi za obstoječo oziroma uvoženo zgodovino, ki je ne želiš ponovno odšteti od trenutnega stanja računa.")
                    }
                }

                Section("Opomba") {
                    TextField("Neobvezno", text: $note, axis: .vertical)
                        .multilineTextAlignment(.leading)
                        .lineLimit(1...4)
                }
            }
            .navigationTitle(transaction == nil ? type.title : "Uredi \(type.title.lowercased())")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") { save() }
                        .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showFundingTransfer) {
                TransactionEditorView(
                    initialType: .transfer,
                    initialTransferAccountID: selectedAccount?.id,
                    initialAmount: cashShortfall > 0 ? cashShortfall : nil
                )
            }
            .alert(
                "Transakcije ni mogoče shraniti",
                isPresented: Binding(
                    get: { saveErrorMessage != nil },
                    set: { if !$0 { saveErrorMessage = nil } }
                )
            ) {
                Button("V redu", role: .cancel) { saveErrorMessage = nil }
            } message: {
                Text(saveErrorMessage ?? "")
            }
        }
    }

    private var canSave: Bool {
        guard quantity > 0, pricePerUnit > 0, fee >= 0, date <= .now else { return false }
        if type == .sell, quantity > availableQuantity || fee > grossAmount { return false }

        if settlementMode == .cashAccount {
            guard let selectedAccount,
                  selectedSettlementAccountIsUsable,
                  selectedAccount.type == .investments,
                  date >= Calendar.current.startOfDay(for: selectedAccount.createdAt) else {
                return false
            }
            if type == .buy, cashShortfall > 0 { return false }
        }
        return true
    }

    private func save() {
        guard canSave else {
            saveErrorMessage = cashShortfall > 0
                ? "Na izbranem investicijskem računu ni dovolj razpoložljivih sredstev za ta nakup."
                : "Preveri količino, ceno, datum in način poravnave."
            return
        }

        let settlementAccount = settlementMode == .cashAccount ? selectedAccount : nil
        let candidate = InvestmentTransaction(
            id: transaction?.id ?? UUID(),
            type: type,
            quantity: quantity,
            pricePerUnit: pricePerUnit,
            fee: fee,
            date: min(date, .now),
            note: note,
            holding: holding,
            settlementMode: settlementMode,
            account: settlementAccount,
            createdAt: transaction?.createdAt ?? .now,
            updatedAt: .now
        )

        let resultingHistory = allTransactions.filter {
            $0.holding?.id == holding.id && $0.id != transaction?.id
        } + [candidate]

        guard InvestmentCalculator.validatesHistory(transactions: resultingHistory) else {
            saveErrorMessage = "Sprememba bi ustvarila neveljavno zgodovino pozicije. Preveri količino in datum nakupov oziroma prodaj."
            return
        }

        if let transaction {
            transaction.type = type
            transaction.quantity = quantity.magnitude
            transaction.pricePerUnit = pricePerUnit.magnitude
            transaction.fee = fee.magnitude
            transaction.date = min(date, .now)
            transaction.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            transaction.settlementMode = settlementMode
            transaction.account = settlementAccount
            transaction.updatedAt = .now
        } else {
            modelContext.insert(candidate)
        }
        holding.updatedAt = .now

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }

    private func quantityString(_ value: Decimal) -> String {
        value.formatted(.number.precision(.fractionLength(0...8)))
    }
}
