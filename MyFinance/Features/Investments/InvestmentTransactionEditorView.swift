import Foundation
import SwiftData
import SwiftUI

struct InvestmentTransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query private var allTransactions: [InvestmentTransaction]

    let holding: Holding
    let transaction: InvestmentTransaction?

    @State private var type: InvestmentTransactionType
    @State private var quantity: Decimal
    @State private var pricePerUnit: Decimal
    @State private var fee: Decimal
    @State private var date: Date
    @State private var note: String
    @State private var saveErrorMessage: String?

    init(
        holding: Holding,
        transaction: InvestmentTransaction? = nil,
        initialType: InvestmentTransactionType = .buy
    ) {
        self.holding = holding
        self.transaction = transaction
        _type = State(initialValue: transaction?.type ?? initialType)
        _quantity = State(initialValue: transaction?.quantity ?? 0)
        _pricePerUnit = State(initialValue: transaction?.pricePerUnit ?? holding.currentPrice)
        _fee = State(initialValue: transaction?.fee ?? 0)
        _date = State(initialValue: transaction?.date ?? .now)
        _note = State(initialValue: transaction?.note ?? "")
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
                        Text(MoneyFormatter.string(cashAmount, currencyCode: holding.currencyCode))
                            .fontWeight(.semibold)
                            .monospacedDigit()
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
        return true
    }

    private func save() {
        guard quantity > 0, pricePerUnit > 0, fee >= 0 else {
            saveErrorMessage = "Vnesi veljavno količino, ceno in strošek."
            return
        }

        let candidate = InvestmentTransaction(
            id: transaction?.id ?? UUID(),
            type: type,
            quantity: quantity,
            pricePerUnit: pricePerUnit,
            fee: fee,
            date: min(date, .now),
            note: note,
            holding: holding,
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
