import Foundation
import SwiftData
import SwiftUI

struct LiabilityEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @Query(sort: [SortDescriptor(\Liability.sortOrder), SortDescriptor(\Liability.createdAt)])
    private var liabilities: [Liability]

    let liability: Liability?

    @State private var name: String
    @State private var type: LiabilityType
    @State private var currentBalance: Decimal
    @State private var originalAmountText: String
    @State private var interestRateText: String
    @State private var monthlyPaymentText: String
    @State private var hasStartDate: Bool
    @State private var startDate: Date
    @State private var hasMaturityDate: Bool
    @State private var maturityDate: Date
    @State private var balanceDate: Date
    @State private var note: String
    @State private var isIncludedInNetWorth: Bool
    @State private var saveErrorMessage: String?

    init(liability: Liability? = nil) {
        self.liability = liability
        _name = State(initialValue: liability?.name ?? "")
        _type = State(initialValue: liability?.type ?? .mortgage)
        _currentBalance = State(initialValue: liability?.currentBalance ?? 0)
        _originalAmountText = State(initialValue: Self.decimalText(liability?.originalAmount))
        _interestRateText = State(initialValue: Self.decimalText(liability?.interestRate))
        _monthlyPaymentText = State(initialValue: Self.decimalText(liability?.monthlyPayment))
        _hasStartDate = State(initialValue: liability?.startDate != nil)
        _startDate = State(initialValue: liability?.startDate ?? .now)
        _hasMaturityDate = State(initialValue: liability?.maturityDate != nil)
        _maturityDate = State(initialValue: liability?.maturityDate ?? .now)
        _balanceDate = State(initialValue: liability?.balanceDate ?? .now)
        _note = State(initialValue: liability?.note ?? "")
        _isIncludedInNetWorth = State(initialValue: liability?.isIncludedInNetWorth ?? true)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Osnovno") {
                    TextField("Naziv", text: $name)

                    Picker("Vrsta", selection: $type) {
                        ForEach(LiabilityType.allCases) { liabilityType in
                            Label(liabilityType.title, systemImage: liabilityType.systemImage)
                                .tag(liabilityType)
                        }
                    }
                }

                Section {
                    TextField("0,00", value: $currentBalance, format: .number)
                        .keyboardType(.decimalPad)

                    LabeledContent("Valuta", value: liability?.currencyCode ?? baseCurrency)

                    DatePicker(
                        "Stanje na dan",
                        selection: $balanceDate,
                        in: ...Date.now,
                        displayedComponents: .date
                    )
                } header: {
                    Text("Trenutni dolg")
                } footer: {
                    Text("Vsako shranjeno stanje postane datirana točka v zgodovini dolga in se v neto premoženju odšteje.")
                }

                Section("Podrobnosti · neobvezno") {
                    TextField("Prvotni znesek", text: $originalAmountText)
                        .keyboardType(.decimalPad)

                    TextField("Obrestna mera (%)", text: $interestRateText)
                        .keyboardType(.decimalPad)

                    TextField("Mesečni obrok", text: $monthlyPaymentText)
                        .keyboardType(.decimalPad)

                    Toggle("Dodaj začetni datum", isOn: $hasStartDate)
                    if hasStartDate {
                        DatePicker("Začetek", selection: $startDate, displayedComponents: .date)
                    }

                    Toggle("Dodaj datum zapadlosti", isOn: $hasMaturityDate)
                    if hasMaturityDate {
                        DatePicker("Zapadlost", selection: $maturityDate, displayedComponents: .date)
                    }
                }

                Section {
                    Toggle("Vključi v neto premoženje", isOn: $isIncludedInNetWorth)
                }

                Section("Opomba") {
                    TextField("Neobvezno", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .navigationTitle(liability == nil ? "Nova obveznost" : "Uredi obveznost")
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
                "Obveznosti ni mogoče shraniti",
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
              currentBalance >= 0,
              balanceDate <= .now,
              optionalDecimal(from: originalAmountText) != .invalid,
              optionalDecimal(from: interestRateText) != .invalid,
              optionalDecimal(from: monthlyPaymentText) != .invalid else {
            return false
        }

        if hasStartDate && hasMaturityDate && maturityDate < startDate {
            return false
        }
        return true
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, currentBalance >= 0 else {
            saveErrorMessage = "Vnesi veljaven naziv in trenutno stanje dolga."
            return
        }

        guard case let .value(originalAmount) = optionalDecimal(from: originalAmountText),
              case let .value(interestRate) = optionalDecimal(from: interestRateText),
              case let .value(monthlyPayment) = optionalDecimal(from: monthlyPaymentText) else {
            saveErrorMessage = "Eden od dodatnih zneskov ni veljavno število."
            return
        }

        if hasStartDate && hasMaturityDate && maturityDate < startDate {
            saveErrorMessage = "Datum zapadlosti ne more biti pred začetnim datumom."
            return
        }

        do {
            let target: Liability
            if let liability {
                target = liability
                liability.name = trimmedName
                liability.type = type
                liability.originalAmount = originalAmount?.magnitude
                liability.interestRate = interestRate?.magnitude
                liability.monthlyPayment = monthlyPayment?.magnitude
                liability.startDate = hasStartDate ? startDate : nil
                liability.maturityDate = hasMaturityDate ? maturityDate : nil
                liability.currencyCode = normalizedCurrencyCode(liability.currencyCode)
                liability.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                liability.isIncludedInNetWorth = isIncludedInNetWorth
                liability.updatedAt = .now
            } else {
                let nextSortOrder = (liabilities.map(\.sortOrder).max() ?? -1) + 1
                target = Liability(
                    name: trimmedName,
                    type: type,
                    currentBalance: currentBalance,
                    originalAmount: originalAmount,
                    interestRate: interestRate,
                    monthlyPayment: monthlyPayment,
                    startDate: hasStartDate ? startDate : nil,
                    maturityDate: hasMaturityDate ? maturityDate : nil,
                    balanceDate: balanceDate,
                    currencyCode: baseCurrency,
                    note: note,
                    isIncludedInNetWorth: isIncludedInNetWorth,
                    sortOrder: nextSortOrder
                )
                modelContext.insert(target)
            }

            try ManualWealthHistoryService.upsertLiabilityBalance(
                for: target,
                balance: currentBalance,
                date: balanceDate,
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
