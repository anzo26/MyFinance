import Foundation
import SwiftData
import SwiftUI

struct AssetEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @Query(sort: [SortDescriptor(\Asset.sortOrder), SortDescriptor(\Asset.createdAt)])
    private var assets: [Asset]

    let asset: Asset?

    @State private var name: String
    @State private var type: AssetType
    @State private var currentValue: Decimal
    @State private var purchaseValueText: String
    @State private var hasPurchaseDate: Bool
    @State private var purchaseDate: Date
    @State private var valuationDate: Date
    @State private var note: String
    @State private var isIncludedInNetWorth: Bool
    @State private var saveErrorMessage: String?

    init(asset: Asset? = nil) {
        self.asset = asset
        _name = State(initialValue: asset?.name ?? "")
        _type = State(initialValue: asset?.type ?? .realEstate)
        _currentValue = State(initialValue: asset?.currentValue ?? 0)
        _purchaseValueText = State(initialValue: Self.decimalText(asset?.purchaseValue))
        _hasPurchaseDate = State(initialValue: asset?.purchaseDate != nil)
        _purchaseDate = State(initialValue: asset?.purchaseDate ?? .now)
        _valuationDate = State(initialValue: asset?.valuationDate ?? .now)
        _note = State(initialValue: asset?.note ?? "")
        _isIncludedInNetWorth = State(initialValue: asset?.isIncludedInNetWorth ?? true)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Osnovno") {
                    TextField("Naziv", text: $name)

                    Picker("Vrsta", selection: $type) {
                        ForEach(AssetType.allCases) { assetType in
                            Label(assetType.title, systemImage: assetType.systemImage)
                                .tag(assetType)
                        }
                    }
                }

                Section {
                    TextField("0,00", value: $currentValue, format: .number)
                        .keyboardType(.decimalPad)

                    LabeledContent("Valuta", value: asset?.currencyCode ?? baseCurrency)

                    DatePicker(
                        "Datum vrednotenja",
                        selection: $valuationDate,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } header: {
                    Text("Trenutna vrednost")
                } footer: {
                    Text("Vsaka shranjena vrednost postane datirana točka v zgodovini premoženja.")
                }

                Section("Nakup · neobvezno") {
                    TextField("Nakupna vrednost", text: $purchaseValueText)
                        .keyboardType(.decimalPad)

                    Toggle("Dodaj datum nakupa", isOn: $hasPurchaseDate)

                    if hasPurchaseDate {
                        DatePicker(
                            "Datum nakupa",
                            selection: $purchaseDate,
                            displayedComponents: .date
                        )
                    }
                }

                Section {
                    Toggle("Vključi v neto premoženje", isOn: $isIncludedInNetWorth)
                } footer: {
                    Text("Izklopi pri postavkah, ki jih želiš evidentirati, vendar jih ne želiš šteti v neto premoženje.")
                }

                Section("Opomba") {
                    TextField("Neobvezno", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .navigationTitle(asset == nil ? "Novo premoženje" : "Uredi premoženje")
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
                "Premoženja ni mogoče shraniti",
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
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && currentValue >= 0
            && valuationDate <= .now
            && optionalDecimal(from: purchaseValueText) != .invalid
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedPurchaseValue = optionalDecimal(from: purchaseValueText)

        guard !trimmedName.isEmpty, currentValue >= 0 else {
            saveErrorMessage = "Vnesi veljaven naziv in vrednost."
            return
        }
        guard case let .value(purchaseValue) = parsedPurchaseValue else {
            saveErrorMessage = "Nakupna vrednost ni veljavno število."
            return
        }

        do {
            let target: Asset
            if let asset {
                target = asset
                asset.name = trimmedName
                asset.type = type
                asset.purchaseValue = purchaseValue?.magnitude
                asset.purchaseDate = hasPurchaseDate ? purchaseDate : nil
                asset.currencyCode = normalizedCurrencyCode(asset.currencyCode)
                asset.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                asset.isIncludedInNetWorth = isIncludedInNetWorth
                asset.updatedAt = .now
            } else {
                let nextSortOrder = (assets.map(\.sortOrder).max() ?? -1) + 1
                target = Asset(
                    name: trimmedName,
                    type: type,
                    currentValue: currentValue,
                    purchaseValue: purchaseValue,
                    purchaseDate: hasPurchaseDate ? purchaseDate : nil,
                    valuationDate: valuationDate,
                    currencyCode: baseCurrency,
                    note: note,
                    isIncludedInNetWorth: isIncludedInNetWorth,
                    sortOrder: nextSortOrder
                )
                modelContext.insert(target)
            }

            try ManualWealthHistoryService.upsertAssetValue(
                for: target,
                value: currentValue,
                date: valuationDate,
                context: modelContext
            )
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }

    private func normalizedCurrencyCode(_ code: String) -> String {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return normalized.isEmpty ? baseCurrency : normalized
    }

    private static func decimalText(_ value: Decimal?) -> String {
        guard let value else { return "" }
        return NSDecimalNumber(decimal: value).stringValue
    }

    private enum OptionalDecimalResult: Equatable {
        case value(Decimal?)
        case invalid
    }

    private func optionalDecimal(from text: String) -> OptionalDecimalResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .value(nil) }

        let normalized = trimmed
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")

        guard let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
              value >= 0 else {
            return .invalid
        }
        return .value(value)
    }
}
