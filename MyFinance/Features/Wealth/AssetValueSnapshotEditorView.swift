import SwiftData
import SwiftUI

struct AssetValueSnapshotEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let asset: Asset
    let snapshot: AssetValueSnapshot?

    @State private var value: Decimal
    @State private var date: Date
    @State private var note: String
    @State private var errorMessage: String?

    init(asset: Asset, snapshot: AssetValueSnapshot? = nil) {
        self.asset = asset
        self.snapshot = snapshot
        _value = State(initialValue: snapshot?.value ?? asset.currentValue)
        _date = State(initialValue: snapshot?.date ?? .now)
        _note = State(initialValue: snapshot?.note ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("0,00", value: $value, format: .number)
                        .keyboardType(.decimalPad)
                    LabeledContent("Valuta", value: asset.currencyCode)
                    DatePicker("Datum", selection: $date, in: ...Date.now, displayedComponents: .date)
                } header: {
                    Text("Vrednotenje")
                } footer: {
                    Text("Vrednost velja od izbranega datuma do naslednje shranjene cenitve.")
                }

                Section("Opomba · neobvezno") {
                    TextField("Npr. cenitev nepremičnine", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .navigationTitle(snapshot == nil ? "Nova cenitev" : "Uredi cenitev")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") { save() }
                        .disabled(value < 0 || date > .now)
                }
            }
            .alert("Cenitve ni mogoče shraniti", isPresented: Binding(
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
            try ManualWealthHistoryService.upsertAssetValue(
                for: asset,
                value: value,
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
