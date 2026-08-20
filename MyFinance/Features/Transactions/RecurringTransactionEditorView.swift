import Foundation
import SwiftData
import SwiftUI

struct RecurringTransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.defaultTransactionAccountID) private var defaultTransactionAccountID = ""
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"

    @Query(sort: \Account.sortOrder) private var accounts: [Account]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    let recurringTransaction: RecurringTransaction?

    @State private var type: TransactionType
    @State private var amountText: String
    @State private var note: String
    @State private var frequency: RecurrenceFrequency
    @State private var scheduledDate: Date
    @State private var isActive: Bool
    @State private var accountID: UUID?
    @State private var transferAccountID: UUID?
    @State private var categoryID: UUID?
    @State private var validationMessage: String?
    @FocusState private var focusedField: FocusedField?

    private let originalFrequency: RecurrenceFrequency?
    private let originalNextDueDate: Date?

    private enum FocusedField: Hashable {
        case amount
        case note
    }

    init(recurringTransaction: RecurringTransaction? = nil) {
        self.recurringTransaction = recurringTransaction
        self.originalFrequency = recurringTransaction?.frequency
        self.originalNextDueDate = recurringTransaction?.nextDueDate

        _type = State(initialValue: recurringTransaction?.type ?? .expense)
        _amountText = State(initialValue: Self.formatAmount(recurringTransaction?.amount))
        _note = State(initialValue: recurringTransaction?.note ?? "")
        _frequency = State(initialValue: recurringTransaction?.frequency ?? .monthly)
        _scheduledDate = State(initialValue: recurringTransaction?.nextDueDate ?? .now)
        _isActive = State(initialValue: recurringTransaction?.isActive ?? true)
        _accountID = State(initialValue: recurringTransaction?.account?.id)
        _transferAccountID = State(initialValue: recurringTransaction?.transferAccount?.id)
        _categoryID = State(initialValue: recurringTransaction?.category?.id)
    }

    private var activeAccounts: [Account] {
        accounts.filter { !$0.isArchived }
    }

    private var destinationAccounts: [Account] {
        activeAccounts.filter { $0.id != accountID }
    }

    private var availableCategories: [Category] {
        let expectedType: CategoryType = type == .income ? .income : .expense
        return categories.filter { !$0.isArchived && $0.type == expectedType }
    }

    private var selectedAccount: Account? {
        guard let accountID else { return nil }
        return activeAccounts.first { $0.id == accountID }
    }

    private var selectedTransferAccount: Account? {
        guard let transferAccountID else { return nil }
        return activeAccounts.first { $0.id == transferAccountID }
    }

    private var selectedCategory: Category? {
        guard let categoryID else { return nil }
        return availableCategories.first { $0.id == categoryID }
    }

    private var accentColor: Color {
        switch type {
        case .expense: .red
        case .income: .green
        case .transfer: .blue
        }
    }

    private var amountPrefix: String {
        switch type {
        case .expense: "−"
        case .income: "+"
        case .transfer: ""
        }
    }

    private var currentCurrencyCode: String {
        selectedAccount?.currencyCode ?? recurringTransaction?.account?.currencyCode ?? baseCurrency
    }

    private var currentCurrencySymbol: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currentCurrencyCode
        formatter.locale = .current
        return formatter.currencySymbol ?? currentCurrencyCode
    }

    private var screenTitle: String {
        recurringTransaction == nil ? "Nova ponavljajoča" : "Uredi ponavljajočo"
    }

    private var saveIsDisabled: Bool {
        if activeAccounts.isEmpty {
            return true
        }
        if type == .transfer && destinationAccounts.isEmpty {
            return true
        }
        return false
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    typePicker
                    amountHero

                    if type == .transfer {
                        transferAccountsCard
                    } else {
                        transactionDetailsCard
                    }

                    scheduleCard
                    noteCard
                    confirmationHint

                    if activeAccounts.isEmpty {
                        warningCard(text: "Najprej dodaj vsaj en aktiven račun v Nastavitve → Računi.")
                    } else if type == .transfer && destinationAccounts.isEmpty {
                        warningCard(text: "Za ponavljajoč prenos potrebuješ vsaj dva aktivna računa.")
                    } else if type != .transfer && availableCategories.isEmpty {
                        warningCard(text: "Za to vrsto transakcije najprej dodaj aktivno kategorijo.")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(screenTitle)
            .navigationBarTitleDisplayMode(.inline)
            .tint(accentColor)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Prekliči")
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        save()
                    } label: {
                        Image(systemName: "checkmark")
                            .fontWeight(.semibold)
                    }
                    .disabled(saveIsDisabled)
                    .accessibilityLabel("Shrani")
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Končano") {
                        focusedField = nil
                    }
                }
            }
            .alert(
                "Ponavljajoče transakcije ni mogoče shraniti",
                isPresented: Binding(
                    get: { validationMessage != nil },
                    set: { if !$0 { validationMessage = nil } }
                )
            ) {
                Button("V redu", role: .cancel) { validationMessage = nil }
            } message: {
                Text(validationMessage ?? "")
            }
            .task {
                selectDefaultAccountIfNeeded()

                if recurringTransaction == nil {
                    await Task.yield()
                    focusedField = .amount
                }
            }
            .onChange(of: activeAccounts.map(\.id)) { _, _ in
                selectDefaultAccountIfNeeded()
            }
            .onChange(of: type) { _, newType in
                categoryID = nil

                if newType != .transfer {
                    transferAccountID = nil
                } else if transferAccountID == accountID {
                    transferAccountID = nil
                }
            }
            .onChange(of: accountID) { _, newAccountID in
                if type == .transfer, transferAccountID == newAccountID {
                    transferAccountID = nil
                }
            }
            .animation(.easeInOut(duration: 0.18), value: type)
        }
    }

    private var typePicker: some View {
        Picker("Vrsta", selection: $type) {
            ForEach(TransactionType.allCases) { transactionType in
                Text(transactionType.title).tag(transactionType)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private var amountHero: some View {
        VStack(spacing: 8) {
            Text("Ponavljajoči znesek")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.7)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if !amountPrefix.isEmpty {
                    Text(amountPrefix)
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .foregroundStyle(accentColor)
                }

                TextField("0,00", text: $amountText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                    .foregroundStyle(accentColor)
                    .focused($focusedField, equals: .amount)
                    .frame(minWidth: 110, maxWidth: 220)

                Text(currentCurrencySymbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(accentColor.opacity(0.9))
            }
            .frame(maxWidth: .infinity)

            Text("Znesek lahko pozneje spremeniš")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
    }

    private var transactionDetailsCard: some View {
        editorCard {
            accountMenu(title: "Račun", selection: $accountID, accounts: activeAccounts)
            editorDivider
            categoryMenu
        }
    }

    private var transferAccountsCard: some View {
        editorCard {
            accountMenu(title: "Iz računa", selection: $accountID, accounts: activeAccounts)

            ZStack {
                editorDivider

                Image(systemName: "arrow.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(accentColor)
                    .frame(width: 28, height: 28)
                    .background(.thinMaterial, in: Circle())
            }

            accountMenu(title: "Na račun", selection: $transferAccountID, accounts: destinationAccounts)
        }
    }

    private var scheduleCard: some View {
        editorCard {
            Menu {
                ForEach(RecurrenceFrequency.allCases) { item in
                    Button {
                        frequency = item
                    } label: {
                        Label(
                            item.title,
                            systemImage: frequency == item ? "checkmark" : item.systemImage
                        )
                    }
                }
            } label: {
                editorSelectionRow(
                    title: "Pogostost",
                    value: frequency.title,
                    systemImage: frequency.systemImage,
                    accent: accentColor,
                    isPlaceholder: false
                )
            }
            .buttonStyle(.plain)

            editorDivider

            HStack(spacing: 12) {
                CategoryIconBadge(
                    systemImage: "calendar",
                    color: accentColor,
                    size: 34,
                    cornerRadius: 10
                )

                Text(recurringTransaction == nil ? "Prvi datum" : "Naslednji datum")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 12)

                DatePicker(
                    "Datum",
                    selection: $scheduledDate,
                    displayedComponents: [.date]
                )
                .labelsHidden()
                .datePickerStyle(.compact)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if recurringTransaction != nil {
                editorDivider

                Toggle(isOn: $isActive) {
                    HStack(spacing: 12) {
                        CategoryIconBadge(
                            systemImage: isActive ? "play.fill" : "pause.fill",
                            color: isActive ? accentColor : .secondary,
                            size: 34,
                            cornerRadius: 10
                        )

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Aktivna")
                                .font(.subheadline)
                            Text(isActive ? "Čaka na naslednji datum" : "Začasno zaustavljena")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
    }

    private var noteCard: some View {
        editorCard {
            HStack(alignment: .top, spacing: 12) {
                CategoryIconBadge(
                    systemImage: "text.alignleft",
                    color: accentColor,
                    size: 34,
                    cornerRadius: 10
                )

                Text("Opomba")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 7)

                Spacer(minLength: 8)

                TextField("Npr. Netflix, najemnina …", text: $note, axis: .vertical)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1...3)
                    .focused($focusedField, equals: .note)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }

    private var confirmationHint: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle")
                .foregroundStyle(.secondary)

            Text("Aplikacija transakcije ne knjiži samodejno. Ko datum zapade, jo potrdiš ali preskočiš v seznamu Ponavljajoče.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
    }

    private var categoryMenu: some View {
        Menu {
            if availableCategories.isEmpty {
                Button("Ni kategorij") { }
                    .disabled(true)
            } else {
                ForEach(availableCategories) { category in
                    Button {
                        categoryID = category.id
                    } label: {
                        Label(
                            category.name,
                            systemImage: categoryID == category.id ? "checkmark" : category.icon
                        )
                    }
                }
            }
        } label: {
            editorSelectionRow(
                title: "Kategorija",
                value: selectedCategory?.name ?? "Izberi kategorijo",
                systemImage: selectedCategory?.icon ?? "square.grid.2x2",
                accent: selectedCategory?.displayColor ?? accentColor,
                isPlaceholder: selectedCategory == nil
            )
        }
        .buttonStyle(.plain)
        .disabled(availableCategories.isEmpty)
    }

    private func accountMenu(
        title: String,
        selection: Binding<UUID?>,
        accounts: [Account]
    ) -> some View {
        let selected = accounts.first { $0.id == selection.wrappedValue }

        return Menu {
            if accounts.isEmpty {
                Button("Ni računov") { }
                    .disabled(true)
            } else {
                ForEach(accounts) { account in
                    Button {
                        selection.wrappedValue = account.id
                    } label: {
                        Label(
                            account.name,
                            systemImage: selection.wrappedValue == account.id
                                ? "checkmark"
                                : account.type.systemImage
                        )
                    }
                }
            }
        } label: {
            editorSelectionRow(
                title: title,
                value: selected?.name ?? "Izberi račun",
                systemImage: selected?.type.systemImage ?? "creditcard",
                accent: selected?.displayColor ?? accentColor,
                isPlaceholder: selected == nil
            )
        }
        .buttonStyle(.plain)
        .disabled(accounts.isEmpty)
    }

    private func editorSelectionRow(
        title: String,
        value: String,
        systemImage: String,
        accent: Color,
        isPlaceholder: Bool
    ) -> some View {
        HStack(spacing: 12) {
            CategoryIconBadge(
                systemImage: systemImage,
                color: accent,
                size: 34,
                cornerRadius: 10
            )

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer(minLength: 12)

            Text(value)
                .font(.subheadline.weight(isPlaceholder ? .regular : .medium))
                .foregroundStyle(isPlaceholder ? Color.secondary : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Image(systemName: "chevron.up.chevron.down")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var editorDivider: some View {
        Divider()
            .padding(.leading, 60)
    }

    private func editorCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.secondary.opacity(0.08), lineWidth: 1)
        }
    }

    private func warningCard(text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func selectDefaultAccountIfNeeded() {
        guard recurringTransaction == nil, accountID == nil else { return }

        if !defaultTransactionAccountID.isEmpty,
           let configuredAccount = activeAccounts.first(where: {
               $0.id.uuidString == defaultTransactionAccountID
           }) {
            accountID = configuredAccount.id
            return
        }

        if let checkingAccount = activeAccounts.first(where: { $0.type == .checking }) {
            accountID = checkingAccount.id
            return
        }

        accountID = activeAccounts.first?.id
    }

    private static func formatAmount(_ amount: Decimal?) -> String {
        guard let amount else { return "" }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = .current
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? ""
    }

    private func parsedAmount() -> Decimal? {
        let normalized = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")

        guard !normalized.isEmpty else { return nil }
        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }

    private func save() {
        guard let amount = parsedAmount(), amount > 0 else {
            validationMessage = "Znesek mora biti večji od 0."
            return
        }

        guard let accountID,
              let account = activeAccounts.first(where: { $0.id == accountID }) else {
            validationMessage = "Izberi aktiven račun."
            return
        }

        let calendar = Calendar.current
        let dueDay = calendar.startOfDay(for: scheduledDate)
        let accountStartDay = calendar.startOfDay(for: account.createdAt)

        if recurringTransaction == nil,
           dueDay < calendar.startOfDay(for: .now) {
            validationMessage = "Prvi datum nove ponavljajoče transakcije ne more biti v preteklosti."
            return
        }

        guard dueDay >= accountStartDay else {
            validationMessage = "Datum ne more biti pred začetkom računa \"\(account.name)\"."
            return
        }

        var transferAccount: Account?
        var category: Category?

        if type == .transfer {
            guard let transferAccountID,
                  let selectedTransfer = activeAccounts.first(where: { $0.id == transferAccountID }) else {
                validationMessage = "Izberi ciljni račun."
                return
            }

            guard selectedTransfer.id != account.id else {
                validationMessage = "Izvorni in ciljni račun ne smeta biti ista."
                return
            }

            let transferStartDay = calendar.startOfDay(for: selectedTransfer.createdAt)
            guard dueDay >= transferStartDay else {
                validationMessage = "Datum ne more biti pred začetkom računa \"\(selectedTransfer.name)\"."
                return
            }

            transferAccount = selectedTransfer
        } else {
            guard let categoryID,
                  let selectedCategory = availableCategories.first(where: { $0.id == categoryID }) else {
                validationMessage = "Izberi aktivno kategorijo."
                return
            }
            category = selectedCategory
        }

        let cleanedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let recurringTransaction {
            let scheduleChanged = originalFrequency != frequency || {
                guard let originalNextDueDate else { return true }
                return !calendar.isDate(originalNextDueDate, inSameDayAs: dueDay)
            }()

            recurringTransaction.type = type
            recurringTransaction.amount = amount.magnitude
            recurringTransaction.note = cleanedNote
            recurringTransaction.frequency = frequency
            recurringTransaction.account = account
            recurringTransaction.transferAccount = transferAccount
            recurringTransaction.category = category
            recurringTransaction.isActive = isActive
            recurringTransaction.updatedAt = .now

            if scheduleChanged {
                recurringTransaction.anchorDate = dueDay
                recurringTransaction.nextDueDate = dueDay
            }
        } else {
            modelContext.insert(
                RecurringTransaction(
                    type: type,
                    amount: amount.magnitude,
                    note: cleanedNote,
                    frequency: frequency,
                    anchorDate: dueDay,
                    nextDueDate: dueDay,
                    isActive: true,
                    account: account,
                    transferAccount: transferAccount,
                    category: category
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
}
