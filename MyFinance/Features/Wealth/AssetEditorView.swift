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
    @State private var showAdvancedOptions = false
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
                Section("Premoženje") {
                    TextField("Naziv", text: $name)

                    Picker("Vrsta", selection: $type) {
                        ForEach(AssetType.allCases) { assetType in
                            Label(assetType.title, systemImage: assetType.systemImage)
                                .tag(assetType)
                        }
                    }
                }

                if asset == nil {
                    Section {
                        TextField("0,00", value: $currentValue, format: .number)
                            .keyboardType(.decimalPad)

                        LabeledContent("Valuta", value: baseCurrency)
                    } header: {
                        Text("Trenutna vrednost")
                    } footer: {
                        Text("Vnesi približno vrednost danes. Kasneje jo posodobiš z enim gumbom.")
                    }
                }

                Section {
                    DisclosureGroup("Dodatne možnosti", isExpanded: $showAdvancedOptions) {
                        if asset == nil {
                            DatePicker(
                                "Vrednost na dan",
                                selection: $valuationDate,
                                in: ...Date.now,
                                displayedComponents: .date
                            )
                        }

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

                        Toggle("Vključi v neto premoženje", isOn: $isIncludedInNetWorth)

                        TextField("Opomba", text: $note, axis: .vertical)
                            .lineLimit(1...4)
                    }
                } footer: {
                    Text("Nakupni podatki, datum, opomba in vključitev v neto premoženje so neobvezni.")
                }
            }
            .navigationTitle(asset == nil ? "Dodaj premoženje" : "Uredi premoženje")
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
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              optionalDecimal(from: purchaseValueText) != .invalid else {
            return false
        }

        if asset == nil {
            return currentValue >= 0 && valuationDate <= .now
        }

        return true
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedPurchaseValue = optionalDecimal(from: purchaseValueText)

        guard !trimmedName.isEmpty else {
            saveErrorMessage = "Vnesi naziv premoženja."
            return
        }
        guard case let .value(purchaseValue) = parsedPurchaseValue else {
            saveErrorMessage = "Nakupna vrednost ni veljavno število."
            return
        }

        do {
            if let asset {
                asset.name = trimmedName
                asset.type = type
                asset.purchaseValue = purchaseValue?.magnitude
                asset.purchaseDate = hasPurchaseDate ? purchaseDate : nil
                asset.currencyCode = normalizedCurrencyCode(asset.currencyCode)
                asset.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                asset.isIncludedInNetWorth = isIncludedInNetWorth
                asset.updatedAt = .now
            } else {
                guard currentValue >= 0, valuationDate <= .now else {
                    saveErrorMessage = "Vnesi veljavno trenutno vrednost."
                    return
                }

                let nextSortOrder = (assets.map(\.sortOrder).max() ?? -1) + 1
                let target = Asset(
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

                try ManualWealthHistoryService.upsertAssetValue(
                    for: target,
                    value: currentValue,
                    date: valuationDate,
                    context: modelContext
                )
            }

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
