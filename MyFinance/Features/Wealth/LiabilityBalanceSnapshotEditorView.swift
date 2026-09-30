import SwiftData
import SwiftUI

struct LiabilityBalanceSnapshotEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let liability: Liability
    let snapshot: LiabilityBalanceSnapshot?

    @State private var balance: Decimal
    @State private var date: Date
    @State private var note: String
    @State private var showAdvancedOptions = false
    @State private var errorMessage: String?

    init(liability: Liability, snapshot: LiabilityBalanceSnapshot? = nil) {
        self.liability = liability
        self.snapshot = snapshot
        _balance = State(initialValue: snapshot?.balance ?? liability.currentBalance)
        _date = State(initialValue: snapshot?.date ?? .now)
        _note = State(initialValue: snapshot?.note ?? "")
        _showAdvancedOptions = State(initialValue: snapshot != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("0,00", value: $balance, format: .number)
                        .keyboardType(.decimalPad)
                    LabeledContent("Valuta", value: liability.currencyCode)
                } header: {
                    Text("Trenutni dolg")
                } footer: {
                    Text("Vnesi znesek, ki ga trenutno še dolguješ.")
                }

                Section {
                    DisclosureGroup("Dodatne možnosti", isExpanded: $showAdvancedOptions) {
                        DatePicker(
                            "Stanje na dan",
                            selection: $date,
                            in: ...Date.now,
                            displayedComponents: .date
                        )

                        TextField("Opomba", text: $note, axis: .vertical)
                            .lineLimit(1...4)
                    }
                }
            }
            .navigationTitle(snapshot == nil ? "Posodobi dolg" : "Uredi stanje")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") { save() }
                        .disabled(balance < 0 || date > .now)
                }
            }
            .alert("Stanja ni mogoče shraniti", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("V redu", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func save() {
        do {
            try ManualWealthHistoryService.upsertLiabilityBalance(
                for: liability,
                balance: balance,
                date: date,
                note: note,
                editing: snapshot,
                context: modelContext
            )
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            errorMessage = error.localizedDescription
        }
    }
}
