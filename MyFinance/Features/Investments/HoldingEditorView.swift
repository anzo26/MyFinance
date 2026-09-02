import Foundation
import SwiftData
import SwiftUI

private enum InitialPositionEntryMode: String, CaseIterable, Identifiable {
    case existing
    case purchase

    var id: String { rawValue }

    var title: String {
        switch self {
        case .existing: return "Obstoječa"
        case .purchase: return "Nov nakup"
        }
    }
}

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
    @State private var currentPrice: Decimal
    @State private var priceUpdatedAt: Date
    @State private var note: String
    @State private var isIncludedInNetWorth: Bool

    @State private var initialEntryMode: InitialPositionEntryMode = .existing
    @State private var initialQuantity: Decimal
    @State private var initialPrice: Decimal
    @State private var initialFee: Decimal
    @State private var initialDate: Date

    @State private var saveErrorMessage: String?
    @State private var showFundingTransfer = false

    init(holding: Holding? = nil) {
        self.holding = holding
        _name = State(initialValue: holding?.name ?? "")
        _symbol = State(initialValue: holding?.symbol ?? "")
        _type = State(initialValue: holding?.type ?? .etf)
        _selectedAccountID = State(initialValue: holding?.account?.id)
        _currentPrice = State(initialValue: holding?.currentPrice ?? 0)
        _priceUpdatedAt = State(initialValue: holding?.priceUpdatedAt ?? .now)
        _note = State(initialValue: holding?.note ?? "")
        _isIncludedInNetWorth = State(initialValue: holding?.isIncludedInNetWorth ?? true)
        _initialQuantity = State(initialValue: 0)
        _initialPrice = State(initialValue: 0)
        _initialFee = State(initialValue: 0)
        _initialDate = State(initialValue: .now)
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
            upTo: holding == nil && initialEntryMode == .purchase ? initialDate : .now
        )
    }

    private var initialCashAmount: Decimal {
        initialQuantity * initialPrice + initialFee
    }

    private var initialCashShortfall: Decimal {
        guard holding == nil,
              initialEntryMode == .purchase,
              let selectedAccountBalance else { return 0 }
        return max(initialCashAmount - selectedAccountBalance, 0)
    }

    private var projectedInitialCash: Decimal? {
        guard initialEntryMode == .purchase, let selectedAccountBalance else { return nil }
        return selectedAccountBalance - initialCashAmount
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Pozicija") {
                    TextField("Naziv", text: $name)
                        .textInputAutocapitalization(.words)

                    TextField("Simbol / ticker (npr. VWCE)", text: $symbol)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()

                    Picker("Vrsta", selection: $type) {
                        ForEach(HoldingType.allCases) { holdingType in
                            Label(holdingType.title, systemImage: holdingType.systemImage)
                                .tag(holdingType)
                        }
                    }
                }

                Section {
                    Picker("Investicijski račun", selection: $selectedAccountID) {
                        Text("Brez računa")
                            .tag(nil as UUID?)

                        ForEach(investmentAccounts) { account in
                            Text(account.isArchived ? "\(account.name) · arhiviran" : account.name)
                                .tag(account.id as UUID?)
                        }
                    }

                    if let selectedAccount, let balance = selectedAccountBalance {
                        LabeledContent("Cash stanje") {
                            Text(amountsHidden ? "******" : MoneyFormatter.string(balance, currencyCode: selectedAccount.currencyCode))
                                .monospacedDigit()
                        }
                    }

                    if investmentAccounts.isEmpty {
                        NavigationLink("Upravljaj račune") {
                            AccountListView()
                        }
                    }
                } header: {
                    Text("Privzeti brokerski račun")
                } footer: {
                    if let selectedAccount {
                        Text("Novi nakupi in prodaje bodo privzeto uporabljali račun \(selectedAccount.name). Stare transakcije vedno ohranijo račun, prek katerega so bile dejansko poravnane.")
                    } else {
                        Text("Račun ni obvezen za uvoz obstoječe pozicije. Za nove nakupe s preverjanjem razpoložljivih sredstev izberi račun vrste Investicije.")
                    }
                }

                if holding == nil {
                    Section {
                        Picker("Začetek spremljanja", selection: $initialEntryMode) {
                            ForEach(InitialPositionEntryMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        TextField("Količina", value: $initialQuantity, format: .number)
                            .keyboardType(.decimalPad)

                        TextField("Nakupna cena na enoto", value: $initialPrice, format: .number)
                            .keyboardType(.decimalPad)

                        TextField("Strošek / provizija", value: $initialFee, format: .number)
                            .keyboardType(.decimalPad)

                        DatePicker(
                            initialEntryMode == .purchase ? "Datum nakupa" : "Datum pozicije",
                            selection: $initialDate,
                            in: ...Date.now,
                            displayedComponents: .date
                        )

                        if initialEntryMode == .purchase {
                            LabeledContent("Skupni strošek") {
                                Text(amountsHidden ? "******" : MoneyFormatter.string(initialCashAmount, currencyCode: baseCurrency))
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                            }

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
                                    Label("Datum nakupa je pred začetkom izbranega računa.", systemImage: "calendar.badge.exclamationmark")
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
                                Label("Za nov nakup izberi investicijski račun.", systemImage: "exclamationmark.triangle")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                        }
                    } header: {
                        Text("Začetna pozicija")
                    } footer: {
                        if initialEntryMode == .existing {
                            Text("Obstoječa pozicija shrani količino in nabavno vrednost, ne da bi ponovno zmanjšala današnje stanje brokerskega računa. To je priporočeno pri prvem uvozu portfelja v My Finance.")
                        } else {
                            Text("Nov nakup zmanjša cash na izbranem investicijskem računu za vrednost nakupa in provizijo. Ne šteje se med odhodke.")
                        }
                    }
                }

                Section {
                    TextField("Trenutna cena na enoto", value: $currentPrice, format: .number)
                        .keyboardType(.decimalPad)

                    LabeledContent("Valuta", value: baseCurrency)

                    DatePicker(
                        "Cena na dan",
                        selection: $priceUpdatedAt,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } header: {
                    Text("Vrednotenje")
                } footer: {
                    Text("Cena se shrani tudi v zgodovino vrednotenja. Pri starejšem datumu najnovejša cenitev ostane trenutna. My Finance še ne uporablja samodejnih tržnih podatkov ali menjalnih tečajev.")
                }

                Section {
                    Toggle("Vključi v neto premoženje", isOn: $isIncludedInNetWorth)
                }

                Section("Opomba") {
                    TextField("Neobvezno", text: $note, axis: .vertical)
                        .multilineTextAlignment(.leading)
                        .lineLimit(1...4)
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

    private var canSave: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard hasName, currentPrice > 0, priceUpdatedAt <= .now else { return false }

        if holding == nil {
            guard initialQuantity > 0,
                  initialPrice > 0,
                  initialFee >= 0,
                  initialDate <= .now,
                  priceUpdatedAt >= Calendar.current.startOfDay(for: initialDate) else {
                return false
            }

            if initialEntryMode == .purchase {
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
                ? "Na izbranem investicijskem računu ni dovolj razpoložljivih sredstev za začetni nakup."
                : "Preveri obvezna polja, datum in izbrani investicijski račun."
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

            do {
                try HoldingPriceHistoryService.upsertPrice(
                    for: holding,
                    price: currentPrice,
                    date: min(priceUpdatedAt, .now),
                    source: .manual,
                    context: modelContext
                )
            } catch {
                modelContext.rollback()
                saveErrorMessage = error.localizedDescription
                return
            }
        } else {
            let nextSortOrder = (holdings.map(\.sortOrder).max() ?? -1) + 1
            let newHolding = Holding(
                name: trimmedName,
                symbol: normalizedSymbol,
                type: type,
                currentPrice: currentPrice,
                priceUpdatedAt: min(priceUpdatedAt, .now),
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
                    date: min(priceUpdatedAt, .now),
                    source: .baseline,
                    holding: newHolding
                )
            )

            let isSettledPurchase = initialEntryMode == .purchase
            modelContext.insert(
                InvestmentTransaction(
                    type: .buy,
                    quantity: initialQuantity,
                    pricePerUnit: initialPrice,
                    fee: initialFee,
                    date: min(initialDate, .now),
                    holding: newHolding,
                    settlementMode: isSettledPurchase ? .cashAccount : .external,
                    account: isSettledPurchase ? selectedAccount : nil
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
}
