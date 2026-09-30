import SwiftData
import SwiftUI

struct HoldingPriceEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query private var allTransactions: [InvestmentTransaction]

    let holding: Holding
    let snapshot: HoldingPriceSnapshot?

    @State private var price: Decimal
    @State private var priceDate: Date
    @State private var showAdvancedOptions = false
    @State private var saveErrorMessage: String?

    init(holding: Holding, snapshot: HoldingPriceSnapshot? = nil) {
        self.holding = holding
        self.snapshot = snapshot
        _price = State(initialValue: snapshot?.price ?? holding.currentPrice)
        _priceDate = State(initialValue: snapshot?.date ?? .now)
    }

    private var quantityOnDate: Decimal {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: priceDate)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? priceDate
        let endOfDay = nextDay.addingTimeInterval(-1)

        return (try? InvestmentCalculator.positionSummary(
            for: holding,
            transactions: allTransactions,
            asOf: min(endOfDay, .now)
        ).quantity) ?? 0
    }

    private var positionValueBinding: Binding<Decimal> {
        Binding(
            get: { price * quantityOnDate },
            set: { newValue in
                if let derived = InvestmentCalculator.unitPrice(
                    totalValue: newValue,
                    quantity: quantityOnDate
                ) {
                    price = derived
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if quantityOnDate > 0 {
                        TextField("Vrednost pozicije", value: positionValueBinding, format: .number)
                            .keyboardType(.decimalPad)

                        LabeledContent("Količina") {
                            Text(quantityString(quantityOnDate))
                                .monospacedDigit()
                        }
                    } else {
                        TextField("Cena na enoto", value: $price, format: .number)
                            .keyboardType(.decimalPad)

                        Label("Na ta datum pozicija nima odprte količine, zato vnesi ceno na enoto.", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    DatePicker(
                        "Vrednost na dan",
                        selection: $priceDate,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } footer: {
                    Text("My Finance iz skupne vrednosti sam izračuna ceno na enoto in jo shrani v zgodovino. Starejši vnos ne prepiše novejše vrednosti.")
                }

                if quantityOnDate > 0 {
                    Section {
                        DisclosureGroup(isExpanded: $showAdvancedOptions) {
                            LabeledContent("Cena na enoto") {
                                Text(MoneyFormatter.string(price, currencyCode: holding.currencyCode))
                                    .monospacedDigit()
                            }
                            LabeledContent("Valuta", value: holding.currencyCode)
                        } label: {
                            Label("Več podrobnosti", systemImage: "info.circle")
                        }
                    }
                }
            }
            .navigationTitle(snapshot == nil ? "Posodobi vrednost" : "Uredi vrednotenje")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") { save() }
                        .disabled(price <= 0 || priceDate > .now)
                }
            }
            .alert(
                "Vrednosti ni mogoče shraniti",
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

    private func save() {
        do {
            try HoldingPriceHistoryService.upsertPrice(
                for: holding,
                price: price,
                date: priceDate,
                source: .manual,
                editing: snapshot,
                context: modelContext
            )
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
        }
    }

    private func quantityString(_ value: Decimal) -> String {
        value.formatted(.number.precision(.fractionLength(0...8)))
    }
}
