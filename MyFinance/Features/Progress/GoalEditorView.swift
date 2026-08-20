import Foundation
import SwiftData
import SwiftUI

struct GoalEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"

    @Query(sort: \Account.sortOrder) private var accounts: [Account]
    @Query(sort: \FinancialGoal.sortOrder) private var goals: [FinancialGoal]

    let goal: FinancialGoal?

    @State private var name: String
    @State private var icon: String
    @State private var color: GoalColor
    @State private var targetAmountText: String
    @State private var manualCurrentAmountText: String
    @State private var trackingMode: GoalTrackingMode
    @State private var linkedAccountID: UUID?
    @State private var hasTargetDate: Bool
    @State private var targetDate: Date
    @State private var validationMessage: String?
    @FocusState private var focusedField: FocusedField?

    private enum FocusedField: Hashable {
        case name
        case targetAmount
        case currentAmount
    }

    private static let supportedIcons = [
        "target",
        "shield.fill",
        "airplane",
        "car.fill",
        "house.fill",
        "gift.fill",
        "graduationcap.fill",
        "heart.fill",
        "chart.line.uptrend.xyaxis",
        "banknote.fill"
    ]

    init(goal: FinancialGoal? = nil) {
        self.goal = goal
        _name = State(initialValue: goal?.name ?? "")
        _icon = State(initialValue: goal?.icon ?? "target")
        _color = State(initialValue: goal?.color ?? .teal)
        _targetAmountText = State(initialValue: Self.formatAmount(goal?.targetAmount))
        _manualCurrentAmountText = State(initialValue: Self.formatAmount(goal?.manualCurrentAmount))
        _trackingMode = State(initialValue: goal?.trackingMode ?? .manual)
        _linkedAccountID = State(initialValue: goal?.linkedAccount?.id)
        _hasTargetDate = State(initialValue: goal?.targetDate != nil)
        _targetDate = State(initialValue: goal?.targetDate ?? Self.defaultTargetDate)
    }

    private var activeAccounts: [Account] {
        accounts.filter { !$0.isArchived }
    }

    private var selectableAccounts: [Account] {
        var result = activeAccounts
        if let existingAccount = goal?.linkedAccount,
           !result.contains(where: { $0.id == existingAccount.id }) {
            result.append(existingAccount)
        }
        return result
    }

    private var selectedAccount: Account? {
        guard let linkedAccountID else { return nil }
        return selectableAccounts.first { $0.id == linkedAccountID }
    }

    private var goalCurrencyCode: String {
        if trackingMode == .accountBalance {
            return selectedAccount?.currencyCode ?? goal?.currencyCode ?? baseCurrency
        }
        return goal?.currencyCode ?? baseCurrency
    }

    private var screenTitle: String {
        goal == nil ? "Nov cilj" : "Uredi cilj"
    }

    private var minimumTargetDate: Date {
        let today = Calendar.current.startOfDay(for: .now)
        guard let existingTargetDate = goal?.targetDate else { return today }
        return min(Calendar.current.startOfDay(for: existingTargetDate), today)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Cilj") {
                    TextField("Npr. Rezerva za nujne primere", text: $name)
                        .textInputAutocapitalization(.sentences)
                        .focused($focusedField, equals: .name)

                    iconPicker
                    colorPicker
                }

                Section {
                    HStack {
                        TextField("0,00", text: $targetAmountText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .targetAmount)

                        Text(goalCurrencyCode)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Ciljni znesek")
                }

                Section {
                    Picker("Način sledenja", selection: $trackingMode) {
                        ForEach(GoalTrackingMode.allCases) { mode in
                            Label(mode.title, systemImage: mode.systemImage)
                                .tag(mode)
                        }
                    }

                    if trackingMode == .manual {
                        HStack {
                            TextField("0,00", text: $manualCurrentAmountText)
                                .keyboardType(.decimalPad)
                                .focused($focusedField, equals: .currentAmount)

                            Text(goalCurrencyCode)
                                .foregroundStyle(.secondary)
                        }
                    } else if selectableAccounts.isEmpty {
                        Label(
                            "Za samodejno sledenje potrebuješ aktiven račun.",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                    } else {
                        Picker("Račun", selection: $linkedAccountID) {
                            Text("Izberi račun").tag(UUID?.none)
                            ForEach(selectableAccounts) { account in
                                Label(account.name, systemImage: account.type.systemImage)
                                    .tag(Optional(account.id))
                            }
                        }
                    }
                } header: {
                    Text("Napredek")
                } footer: {
                    Text(trackingMode.explanation)
                }

                Section {
                    Toggle("Dodaj rok", isOn: $hasTargetDate.animation())

                    if hasTargetDate {
                        DatePicker(
                            "Rok",
                            selection: $targetDate,
                            in: minimumTargetDate...,
                            displayedComponents: .date
                        )
                    }
                } header: {
                    Text("Rok")
                } footer: {
                    Text("Rok je informativen. Če ga dodaš, lahko My Finance izračuna potreben mesečni napredek.")
                }
            }
            .navigationTitle(screenTitle)
            .navigationBarTitleDisplayMode(.inline)
            .tint(color.color)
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
                        focusedField = nil
                    }
                }
            }
            .alert(
                "Cilja ni mogoče shraniti",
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
                if goal == nil {
                    await Task.yield()
                    focusedField = .name
                }
                selectDefaultAccountIfNeeded()
            }
            .onChange(of: trackingMode) { _, mode in
                if mode == .manual {
                    linkedAccountID = nil
                } else {
                    selectDefaultAccountIfNeeded()
                }
            }
            .onChange(of: selectableAccounts.map(\.id)) { _, _ in
                selectDefaultAccountIfNeeded()
            }
        }
    }

    private var iconPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Self.supportedIcons, id: \.self) { item in
                    Button {
                        icon = item
                    } label: {
                        CategoryIconBadge(
                            systemImage: item,
                            color: color.color,
                            size: 40,
                            cornerRadius: 11
                        )
                        .overlay {
                            if icon == item {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(color.color, lineWidth: 2)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Izberi ikono")
                    .accessibilityAddTraits(icon == item ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var colorPicker: some View {
        HStack(spacing: 14) {
            ForEach(GoalColor.allCases) { item in
                Button {
                    color = item
                } label: {
                    Circle()
                        .fill(item.color)
                        .frame(width: 28, height: 28)
                        .overlay {
                            if color == item {
                                Image(systemName: "checkmark")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(color == item ? .isSelected : [])
            }
        }
        .padding(.vertical, 2)
    }

    private func selectDefaultAccountIfNeeded() {
        guard trackingMode == .accountBalance else { return }

        if let linkedAccountID,
           selectableAccounts.contains(where: { $0.id == linkedAccountID }) {
            return
        }

        linkedAccountID = activeAccounts.first?.id
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            validationMessage = "Vnesi ime cilja."
            return
        }

        guard let targetAmount = parsedAmount(targetAmountText), targetAmount > 0 else {
            validationMessage = "Ciljni znesek mora biti večji od 0."
            return
        }

        let manualCurrentAmount: Decimal
        if trackingMode == .manual {
            guard let parsed = parsedAmount(manualCurrentAmountText), parsed >= 0 else {
                validationMessage = "Trenutni napredek mora biti 0 ali več."
                return
            }
            manualCurrentAmount = parsed
        } else {
            manualCurrentAmount = goal?.manualCurrentAmount ?? 0
            guard let selectedAccount else {
                validationMessage = "Izberi račun za samodejno sledenje."
                return
            }
            if selectedAccount.isArchived {
                validationMessage = "Izbrani račun je arhiviran. Izberi aktiven račun."
                return
            }
        }

        let currencyCode = trackingMode == .accountBalance
            ? selectedAccount?.currencyCode ?? baseCurrency
            : (goal?.currencyCode ?? baseCurrency)

        if let goal {
            goal.name = trimmedName
            goal.icon = icon
            goal.color = color
            goal.targetAmount = targetAmount.magnitude
            goal.manualCurrentAmount = manualCurrentAmount.magnitude
            goal.currencyCode = currencyCode
            goal.trackingMode = trackingMode
            goal.linkedAccount = trackingMode == .accountBalance ? selectedAccount : nil
            goal.targetDate = hasTargetDate ? targetDate : nil
            goal.updatedAt = .now
        } else {
            let nextSortOrder = (goals.map(\.sortOrder).max() ?? -1) + 1
            modelContext.insert(
                FinancialGoal(
                    name: trimmedName,
                    icon: icon,
                    color: color,
                    targetAmount: targetAmount,
                    manualCurrentAmount: manualCurrentAmount,
                    currencyCode: currencyCode,
                    trackingMode: trackingMode,
                    targetDate: hasTargetDate ? targetDate : nil,
                    sortOrder: nextSortOrder,
                    linkedAccount: trackingMode == .accountBalance ? selectedAccount : nil
                )
            )
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            validationMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }

    private func parsedAmount(_ text: String) -> Decimal? {
        let normalized = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")

        if normalized.isEmpty {
            return 0
        }

        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }

    private static func formatAmount(_ amount: Decimal?) -> String {
        guard let amount else { return "" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: "sl_SI")
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? ""
    }

    private static var defaultTargetDate: Date {
        Calendar.current.date(byAdding: .year, value: 1, to: .now) ?? .now
    }
}
