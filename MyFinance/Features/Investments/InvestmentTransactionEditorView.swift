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
    @State private var cashAmount: Decimal
    @State private var fee: Decimal
    @State private var date: Date
    @State private var note: String
    @State private var settlementMode: InvestmentSettlementMode
    @State private var selectedAccountID: UUID?
    @State private var showAdvancedOptions = false
    @State private var saveErrorMessage: String?
    @State private var showFundingTransfer = false

    init(
        holding: Holding,
        transaction: InvestmentTransaction? = nil,
        initialType: InvestmentTransactionType = .buy
    ) {
        self.holding = holding
        self.transaction = transaction

        _type = State(initialValue: transaction?.type ?? initialType)
        _quantity = State(initialValue: transaction?.quantity ?? 0)
        _cashAmount = State(initialValue: transaction?.cashAmount ?? 0)
        _fee = State(initialValue: transaction?.fee ?? 0)
        _date = State(initialValue: transaction?.date ?? .now)
        _note = State(initialValue: transaction?.note ?? "")
        _settlementMode = State(initialValue: transaction?.settlementMode ?? .external)
        _selectedAccountID = State(initialValue: transaction?.account?.id)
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

    private var derivedPricePerUnit: Decimal? {
        InvestmentCalculator.executionPrice(
            type: type,
            cashAmount: cashAmount,
            quantity: quantity,
            fee: fee
        )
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
                    TextField("Količina", value: $quantity, format: .number)
                        .keyboardType(.decimalPad)

                    TextField(amountFieldTitle, value: $cashAmount, format: .number)
                        .keyboardType(.decimalPad)

                    DatePicker(
                        "Datum",
                        selection: $date,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } header: {
                    Text(type.title)
                } footer: {
                    if type == .buy {
                        Text("Vnesi skupni znesek, ki si ga plačal. Cena na enoto se izračuna samodejno.")
                    } else {
                        Text("Vnesi neto znesek, ki si ga prejel. Na izbrani datum je na voljo \(quantityString(availableQuantity)) enot.")
                    }
                }

                if let derivedPricePerUnit {
                    Section {
                        HStack {
                            Text(type == .buy ? "Skupni vložek" : "Prejeto")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(amountsHidden ? "******" : MoneyFormatter.string(cashAmount, currencyCode: holding.currencyCode))
                                .fontWeight(.semibold)
                                .monospacedDigit()
                        }

                        if !amountsHidden {
                            LabeledContent("Cena na enoto") {
                                Text(MoneyFormatter.string(derivedPricePerUnit, currencyCode: holding.currencyCode))
                                    .monospacedDigit()
                            }
                        }
                    }
                }

                Section {
                    DisclosureGroup(isExpanded: $showAdvancedOptions) {
                        advancedOptions
                    } label: {
                        Label("Več možnosti", systemImage: "slider.horizontal.3")
                    }
                } footer: {
                    Text("Za običajen vnos tega razdelka ni treba odpirati. Privzeto nakup ali prodaja ne spreminja cash stanja investicijskega računa.")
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

    @ViewBuilder
    private var advancedOptions: some View {
        TextField(type == .buy ? "Provizija (vključena v vložek)" : "Provizija (že odšteta)", value: $fee, format: .number)
            .keyboardType(.decimalPad)

        Toggle("Upoštevaj na brokerskem cash računu", isOn: settlesThroughAccount)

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

        TextField("Opomba (neobvezno)", text: $note, axis: .vertical)
            .multilineTextAlignment(.leading)
            .lineLimit(1...4)
    }

    private var amountFieldTitle: String {
        type == .buy ? "Vloženi znesek" : "Prejeti znesek"
    }

    private var canSave: Bool {
        guard quantity > 0,
              cashAmount > 0,
              fee >= 0,
              date <= .now,
              derivedPricePerUnit != nil else {
            return false
        }

        if type == .sell, quantity > availableQuantity { return false }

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
        guard canSave, let pricePerUnit = derivedPricePerUnit else {
            saveErrorMessage = cashShortfall > 0
                ? "Na izbranem investicijskem računu ni dovolj razpoložljivih sredstev za ta nakup."
                : "Preveri količino, znesek in datum."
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
