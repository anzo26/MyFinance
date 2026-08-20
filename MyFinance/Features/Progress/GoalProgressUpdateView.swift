import Foundation
import SwiftData
import SwiftUI

struct GoalProgressUpdateView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let goal: FinancialGoal

    @State private var amountText: String
    @State private var validationMessage: String?
    @FocusState private var amountFocused: Bool

    init(goal: FinancialGoal) {
        self.goal = goal
        _amountText = State(initialValue: Self.formatAmount(goal.manualCurrentAmount))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("0,00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .focused($amountFocused)

                        Text(goal.currencyCode)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Trenutno prihranjeno")
                } footer: {
                    Text("Vnesi skupni trenutni znesek za ta cilj. To ne ustvari finančne transakcije in ne spremeni stanja računov.")
                }
            }
            .navigationTitle("Posodobi napredek")
            .navigationBarTitleDisplayMode(.inline)
            .tint(goal.displayColor)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") {
                        save()
                    }
                    .fontWeight(.semibold)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Končano") {
                        amountFocused = false
                    }
                }
            }
            .alert(
                "Napredka ni mogoče shraniti",
                isPresented: Binding(
                    get: { validationMessage != nil },
                    set: { if !$0 { validationMessage = nil } }
                )
            ) {
                Button("V redu", role: .cancel) {
                    validationMessage = nil
                }
            } message: {
                Text(validationMessage ?? "")
            }
            .task {
                await Task.yield()
                amountFocused = true
            }
        }
    }

    private func save() {
        let normalized = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")

        guard let amount = Decimal(
            string: normalized.isEmpty ? "0" : normalized,
            locale: Locale(identifier: "en_US_POSIX")
        ), amount >= 0 else {
            validationMessage = "Vnesi veljaven znesek 0 ali več."
            return
        }

        goal.manualCurrentAmount = amount.magnitude
        goal.updatedAt = .now

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            validationMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }

    private static func formatAmount(_ amount: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: "sl_SI")
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? ""
    }
}
