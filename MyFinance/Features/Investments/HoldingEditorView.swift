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

    let holding: Holding?

    @State private var name: String
    @State private var symbol: String
    @State private var type: HoldingType
    @State private var selectedAccountID: UUID?
    @State private var currentPrice: Decimal
    @State private var priceUpdatedAt: Date
    @State private var note: String
    @State private var isIncludedInNetWorth: Bool

    // Initial buy is only shown when creating a new holding. Existing quantity
    // is always changed through explicit investment transactions.
    @State private var initialQuantity: Decimal
    @State private var initialPrice: Decimal
    @State private var initialFee: Decimal
    @State private var initialDate: Date

    @State private var saveErrorMessage: String?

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
            transactions: financeTransactions
        )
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
                } header: {
                    Text("Račun · neobvezno")
                } footer: {
                    if let selectedAccount {
                        let balance = selectedAccountBalance ?? 0
                        if balance != 0 {
                            let balanceText = amountsHidden
                                ? "denarno stanje"
                                : "stanje \(MoneyFormatter.string(balance, currencyCode: selectedAccount.currencyCode))"
                            Text("Račun \(selectedAccount.name) ima \(balanceText). To bo v neto premoženju prišteto poleg vrednosti pozicij. Poveži ga samo, če predstavlja denarna sredstva pri brokerju, ne celotne vrednosti portfelja.")
                        } else if selectedAccount.isArchived {
                            Text("Pozicija ostaja povezana z arhiviranim investicijskim računom. Nakupi in prodaje ne spreminjajo njegovega denarnega stanja.")
                        } else {
                            Text("Povezava je organizacijska. Nakupi in prodaje ne ustvarjajo prihodkov ali odhodkov; stanje računa naj predstavlja samo denarna sredstva pri brokerju.")
                        }
                    } else if investmentAccounts.isEmpty {
                        Text("Če želiš pozicijo povezati z brokerjem, najprej ustvari račun vrste Investicije. Povezava ni obvezna.")
                    } else {
                        Text("Povezava z investicijskim računom ni obvezna. Če jo uporabiš, naj stanje računa predstavlja samo denarna sredstva pri brokerju.")
                    }
                }

                if holding == nil {
                    Section {
                        TextField("Količina", value: $initialQuantity, format: .number)
                            .keyboardType(.decimalPad)

                        TextField("Nakupna cena na enoto", value: $initialPrice, format: .number)
                            .keyboardType(.decimalPad)

                        TextField("Strošek / provizija", value: $initialFee, format: .number)
                            .keyboardType(.decimalPad)

                        DatePicker(
                            "Datum nakupa",
                            selection: $initialDate,
                            in: ...Date.now,
                            displayedComponents: .date
                        )
                    } header: {
                        Text("Začetni nakup")
                    } footer: {
                        Text("Začetna količina se shrani kot pravi nakup. Kasnejše spremembe količine vedno vnašaj kot nov nakup ali prodajo.")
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
                    Text("My Finance še ne uporablja menjalnih tečajev ali tržnih podatkov. Ceno vnesi v osnovni valuti aplikacije.")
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
            return initialQuantity > 0
                && initialPrice > 0
                && initialFee >= 0
                && initialDate <= .now
                && priceUpdatedAt >= Calendar.current.startOfDay(for: initialDate)
        }
        return true
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        guard !trimmedName.isEmpty, currentPrice > 0 else {
            saveErrorMessage = "Vnesi naziv in veljavno trenutno ceno."
            return
        }

        if let holding {
            holding.name = trimmedName
            holding.symbol = normalizedSymbol
            holding.type = type
            holding.account = selectedAccount
            holding.currentPrice = currentPrice.magnitude
            holding.priceUpdatedAt = min(priceUpdatedAt, .now)
            holding.currencyCode = normalizedCurrencyCode(baseCurrency)
            holding.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            holding.isIncludedInNetWorth = isIncludedInNetWorth
            holding.updatedAt = .now
        } else {
            guard initialQuantity > 0, initialPrice > 0, initialFee >= 0 else {
                saveErrorMessage = "Za novo investicijo vnesi veljavno začetno količino in nakupno ceno."
                return
            }
            guard priceUpdatedAt >= Calendar.current.startOfDay(for: initialDate) else {
                saveErrorMessage = "Datum trenutne cene ne more biti pred datumom začetnega nakupa."
                return
            }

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
                InvestmentTransaction(
                    type: .buy,
                    quantity: initialQuantity,
                    pricePerUnit: initialPrice,
                    fee: initialFee,
                    date: min(initialDate, .now),
                    holding: newHolding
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
