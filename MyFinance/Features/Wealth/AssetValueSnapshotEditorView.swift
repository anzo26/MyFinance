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
    @State private var showAdvancedOptions = false
    @State private var errorMessage: String?

    init(asset: Asset, snapshot: AssetValueSnapshot? = nil) {
        self.asset = asset
        self.snapshot = snapshot
        _value = State(initialValue: snapshot?.value ?? asset.currentValue)
        _date = State(initialValue: snapshot?.date ?? .now)
        _note = State(initialValue: snapshot?.note ?? "")
        _showAdvancedOptions = State(initialValue: snapshot != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("0,00", value: $value, format: .number)
                        .keyboardType(.decimalPad)
                    LabeledContent("Valuta", value: asset.currencyCode)
                } header: {
                    Text("Trenutna vrednost")
                } footer: {
                    Text("Vnesi trenutno ocenjeno vrednost premoženja.")
                }

                Section {
                    DisclosureGroup("Dodatne možnosti", isExpanded: $showAdvancedOptions) {
                        DatePicker(
                            "Vrednost na dan",
                            selection: $date,
                            in: ...Date.now,
                            displayedComponents: .date
                        )

                        TextField("Opomba", text: $note, axis: .vertical)
                            .lineLimit(1...4)
                    }
                }
            }
            .navigationTitle(snapshot == nil ? "Posodobi vrednost" : "Uredi vrednost")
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
            .alert("Vrednosti ni mogoče shraniti", isPresented: Binding(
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
