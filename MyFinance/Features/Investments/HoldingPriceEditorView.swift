import SwiftData
import SwiftUI

struct HoldingPriceEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let holding: Holding

    @State private var price: Decimal
    @State private var priceDate: Date
    @State private var saveErrorMessage: String?

    init(holding: Holding) {
        self.holding = holding
        _price = State(initialValue: holding.currentPrice)
        _priceDate = State(initialValue: holding.priceUpdatedAt)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Cena na enoto", value: $price, format: .number)
                        .keyboardType(.decimalPad)
                    LabeledContent("Valuta", value: holding.currencyCode)
                    DatePicker(
                        "Cena na dan",
                        selection: $priceDate,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } footer: {
                    Text("Posodobitev cene spremeni trenutno tržno vrednost in nerealiziran dobiček ali izgubo. Količine in nabavna cena ostanejo nespremenjene.")
                }
            }
            .navigationTitle("Posodobi ceno")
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
                "Cene ni mogoče shraniti",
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
        guard price > 0 else {
            saveErrorMessage = "Vnesi veljavno ceno."
            return
        }

        holding.currentPrice = price.magnitude
        holding.priceUpdatedAt = min(priceDate, .now)
        holding.updatedAt = .now

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }
}
