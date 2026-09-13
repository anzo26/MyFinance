import Foundation
import SwiftData
import SwiftUI

struct HoldingEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Account.sortOrder), SortDescriptor(\Account.createdAt)])
    private var accounts: [Account]
    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var holdings: [Holding]
    @Query private var financeTransactions: [FinanceTransaction]
    @Query private var investmentTransactions: [InvestmentTransaction]

    let holding: Holding?

    @State private var name: String
    @State private var symbol: String
    @State private var type: HoldingType
    @State private var selectedAccountID: UUID?
    @State private var note: String
    @State private var isIncludedInNetWorth: Bool

    @State private var initialQuantity: Decimal
    @State private var initialInvestedAmount: Decimal
    @State private var initialCurrentValue: Decimal
    @State private var initialFee: Decimal
    @State private var initialDate: Date
    @State private var settleInitialThroughAccount: Bool
    @State private var showAdvancedOptions = false

    @State private var saveErrorMessage: String?
    @State private var showFundingTransfer = false

    init(holding: Holding? = nil) {
        self.holding = holding
        _name = State(initialValue: holding?.name ?? "")
        _symbol = State(initialValue: holding?.symbol ?? "")
        _type = State(initialValue: holding?.type ?? .etf)
        _selectedAccountID = State(initialValue: holding?.account?.id)
        _note = State(initialValue: holding?.note ?? "")
        _isIncludedInNetWorth = State(initialValue: holding?.isIncludedInNetWorth ?? true)

        _initialQuantity = State(initialValue: 0)
        _initialInvestedAmount = State(initialValue: 0)
        _initialCurrentValue = State(initialValue: 0)
        _initialFee = State(initialValue: 0)
        _initialDate = State(initialValue: .now)
        _settleInitialThroughAccount = State(initialValue: false)
    }

    private var investmentAccounts: [Account] {
        accounts.filter { account in
            guard account.type == .investments else { return false }
            return !account.isArchived || account.id == holding?.account?.id
        }
    }

    private var selectedAccount: Account? {
        guard let selectedAccountID else { return nil }
        return investmentAccounts.first { $0.id == selectedAccountID }
    }

    private var selectedAccountBalance: Decimal? {
        guard let selectedAccount else { return nil }
        return FinanceCalculator.balance(
            for: selectedAccount,
            transactions: financeTransactions,
            investmentTransactions: investmentTransactions,
            upTo: initialDate
        )
    }

    private var derivedPurchasePrice: Decimal? {
        InvestmentCalculator.executionPrice(
            type: .buy,
            cashAmount: initialInvestedAmount,
            quantity: initialQuantity,
            fee: initialFee
        )
    }

    private var derivedCurrentPrice: Decimal? {
        InvestmentCalculator.unitPrice(
            totalValue: initialCurrentValue,
            quantity: initialQuantity
        )
    }

    private var initialProfitLoss: Decimal {
        initialCurrentValue - initialInvestedAmount
    }

    private var initialReturnPercentage: Double? {
        guard initialInvestedAmount > 0 else { return nil }
        return (initialProfitLoss / initialInvestedAmount * 100).doubleValue
    }

    private var initialCashShortfall: Decimal {
        guard holding == nil,
              settleInitialThroughAccount,
              let selectedAccountBalance else { return 0 }
        return max(initialInvestedAmount - selectedAccountBalance, 0)
    }

    private var projectedInitialCash: Decimal? {
        guard settleInitialThroughAccount,
              let selectedAccountBalance else { return nil }
        return selectedAccountBalance - initialInvestedAmount
    }

    private var settlementBinding: Binding<Bool> {
        Binding(
            get: { settleInitialThroughAccount },
            set: { enabled in
                settleInitialThroughAccount = enabled
                if enabled, selectedAccountID == nil {
                    selectedAccountID = investmentAccounts.first(where: { !$0.isArchived })?.id
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Investicija") {
                    TextField("Naziv", text: $name)
                        .textInputAutocapitalization(.words)

                    TextField("Ticker (neobvezno)", text: $symbol)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()

                    Picker("Vrsta", selection: $type) {
                        ForEach(HoldingType.allCases) { holdingType in
                            Label(holdingType.title, systemImage: holdingType.systemImage)
                                .tag(holdingType)
                        }
                    }
                }

                if holding == nil {
                    Section {
                        TextField("Količina", value: $initialQuantity, format: .number)
                            .keyboardType(.decimalPad)

                        TextField("Vloženo", value: $initialInvestedAmount, format: .number)
                            .keyboardType(.decimalPad)

                        TextField("Trenutna vrednost", value: $initialCurrentValue, format: .number)
                            .keyboardType(.decimalPad)

                        if initialQuantity > 0,
                           initialInvestedAmount > 0,
                           initialCurrentValue > 0 {
                            HStack {
                                Text("Donos")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                if amountsHidden {
                                    Text("******")
                                        .monospacedDigit()
                                } else {
                                    HStack(spacing: 5) {
                                        Text(MoneyFormatter.signedString(initialProfitLoss, currencyCode: baseCurrency))
                                        if let initialReturnPercentage {
                                            Text("(\(signedPercentage(initialReturnPercentage)))")
                                                .font(.caption)
                                        }
                                    }
                                    .fontWeight(.semibold)
                                    .foregroundStyle(profitLossColor(initialProfitLoss))
                                    .monospacedDigit()
                                }
                            }
                        }
                    } header: {
                        Text("Trenutno stanje")
                    } footer: {
                        Text("Vnesi tri podatke, ki jih običajno vidiš pri brokerju. My Finance sam izračuna ceno na enoto in nabavno vrednost.")
                    }
                }

                Section {
                    DisclosureGroup(isExpanded: $showAdvancedOptions) {
                        advancedOptions
                    } label: {
                        Label("Več možnosti", systemImage: "slider.horizontal.3")
                    }
                } footer: {
                    if holding == nil {
                        Text("Če želiš samo spremljati trenutno stanje investicije, tega razdelka ni treba odpirati. Privzeti vnos ne spremeni cash stanja nobenega računa.")
                    } else {
                        Text("Tukaj lahko spremeniš privzeti brokerski račun, vključitev v neto premoženje ali opombo. Vrednost pozicije posodobi na zaslonu investicije.")
                    }
                }
            }
            .navigationTitle(holding == nil ? "Nova investicija" : "Uredi investicijo")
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
                    initialAmount: initialCashShortfall > 0 ? initialCashShortfall : nil
                )
            }
            .alert(
                "Investicije ni mogoče shraniti",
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
        if holding == nil {
            DatePicker(
                "Datum začetnega vnosa",
                selection: $initialDate,
                in: ...Date.now,
                displayedComponents: .date
            )

            TextField("Provizija (vključena v vložek)", value: $initialFee, format: .number)
                .keyboardType(.decimalPad)
        }

        if investmentAccounts.isEmpty {
            NavigationLink("Upravljaj investicijske račune") {
                AccountListView()
            }
        } else {
            Picker("Broker / račun", selection: $selectedAccountID) {
                Text("Brez računa")
                    .tag(nil as UUID?)

                ForEach(investmentAccounts) { account in
                    Text(account.isArchived ? "\(account.name) · arhiviran" : account.name)
                        .tag(account.id as UUID?)
                }
            }
        }

        if holding == nil {
            Toggle("Upoštevaj vložek na cash računu", isOn: settlementBinding)

            if settleInitialThroughAccount {
                if let selectedAccount, let balance = selectedAccountBalance {
                    LabeledContent("Razpoložljivo") {
                        Text(amountsHidden ? "******" : MoneyFormatter.string(balance, currencyCode: selectedAccount.currencyCode))
                            .monospacedDigit()
                    }

                    if let projectedInitialCash {
                        LabeledContent("Po nakupu") {
                            Text(amountsHidden ? "******" : MoneyFormatter.string(projectedInitialCash, currencyCode: selectedAccount.currencyCode))
                                .fontWeight(.semibold)
                                .foregroundStyle(projectedInitialCash < 0 ? Color.red : Color.primary)
                                .monospacedDigit()
                        }
                    }

                    if initialDate < Calendar.current.startOfDay(for: selectedAccount.createdAt) {
                        Label("Datum je pred začetkom izbranega računa.", systemImage: "calendar.badge.exclamationmark")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    } else if initialCashShortfall > 0 {
                        Label(
                            amountsHidden
                                ? "Na računu ni dovolj sredstev."
                                : "Manjka \(MoneyFormatter.string(initialCashShortfall, currencyCode: selectedAccount.currencyCode)).",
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
                } else {
                    Label("Za cash poravnavo izberi investicijski račun.", systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }

        Toggle("Vključi v neto premoženje", isOn: $isIncludedInNetWorth)

        TextField("Opomba (neobvezno)", text: $note, axis: .vertical)
            .multilineTextAlignment(.leading)
            .lineLimit(1...4)

    }

    private var canSave: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard hasName else { return false }

        if holding == nil {
            guard initialQuantity > 0,
                  initialInvestedAmount > 0,
                  initialCurrentValue > 0,
                  initialFee >= 0,
                  initialDate <= .now,
                  derivedPurchasePrice != nil,
                  derivedCurrentPrice != nil else {
                return false
            }

            if settleInitialThroughAccount {
                guard let selectedAccount,
                      !selectedAccount.isArchived,
                      selectedAccount.type == .investments,
                      initialDate >= Calendar.current.startOfDay(for: selectedAccount.createdAt),
                      initialCashShortfall == 0 else {
                    return false
                }
            }
        }

        return true
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        guard canSave else {
            saveErrorMessage = initialCashShortfall > 0
                ? "Na izbranem investicijskem računu ni dovolj razpoložljivih sredstev za ta nakup."
                : "Preveri naziv, količino, vloženi znesek in trenutno vrednost."
            return
        }

        if let holding {
            holding.name = trimmedName
            holding.symbol = normalizedSymbol
            holding.type = type
            holding.account = selectedAccount
            holding.currencyCode = normalizedCurrencyCode(baseCurrency)
            holding.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            holding.isIncludedInNetWorth = isIncludedInNetWorth
            holding.updatedAt = .now
        } else {
            guard let purchasePrice = derivedPurchasePrice,
                  let currentPrice = derivedCurrentPrice else {
                saveErrorMessage = "Iz vnesenih podatkov ni mogoče izračunati cene na enoto."
                return
            }

            let now = Date.now
            let nextSortOrder = (holdings.map(\.sortOrder).max() ?? -1) + 1
            let newHolding = Holding(
                name: trimmedName,
                symbol: normalizedSymbol,
                type: type,
                currentPrice: currentPrice,
                priceUpdatedAt: now,
                currencyCode: baseCurrency,
                account: selectedAccount,
                note: note,
                isIncludedInNetWorth: isIncludedInNetWorth,
                sortOrder: nextSortOrder
            )
            modelContext.insert(newHolding)
            modelContext.insert(
                HoldingPriceSnapshot(
                    price: currentPrice,
                    date: now,
                    source: .baseline,
                    holding: newHolding
                )
            )

            modelContext.insert(
                InvestmentTransaction(
                    type: .buy,
                    quantity: initialQuantity,
                    pricePerUnit: purchasePrice,
                    fee: initialFee,
                    date: min(initialDate, now),
                    holding: newHolding,
                    settlementMode: settleInitialThroughAccount ? .cashAccount : .external,
                    account: settleInitialThroughAccount ? selectedAccount : nil
                )
            )
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }

    private func normalizedCurrencyCode(_ code: String) -> String {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return normalized.isEmpty ? "EUR" : normalized
    }

    private func signedPercentage(_ value: Double) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + value.formatted(.number.precision(.fractionLength(1))) + " %"
    }

    private func profitLossColor(_ value: Decimal) -> Color {
        if value > 0 { return .green }
        if value < 0 { return .red }
        return .secondary
    }
}
