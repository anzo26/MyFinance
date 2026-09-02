import SwiftData
import SwiftUI

struct HoldingPriceEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let holding: Holding
    let snapshot: HoldingPriceSnapshot?

    @State private var price: Decimal
    @State private var priceDate: Date
    @State private var saveErrorMessage: String?

    init(holding: Holding, snapshot: HoldingPriceSnapshot? = nil) {
        self.holding = holding
        self.snapshot = snapshot
        _price = State(initialValue: snapshot?.price ?? holding.currentPrice)
        _priceDate = State(initialValue: snapshot?.date ?? .now)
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
                    Text("Cena se shrani v zgodovino vrednotenja. Če dodaš starejši datum, trenutna cena ostane najnovejša shranjena cenitev.")
                }
            }
            .navigationTitle(snapshot == nil ? "Dodaj ceno" : "Uredi ceno")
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
}
