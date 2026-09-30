import Foundation
import SwiftData
import SwiftUI

struct TransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.defaultTransactionAccountID) private var defaultTransactionAccountID = ""
    @AppStorage(AppStorageKeys.lastExpenseCategoryID) private var lastExpenseCategoryID = ""
    @AppStorage(AppStorageKeys.lastIncomeCategoryID) private var lastIncomeCategoryID = ""
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"

    @Query(sort: \Account.sortOrder) private var accounts: [Account]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    let transaction: FinanceTransaction?

    @State private var type: TransactionType
    @State private var amountText: String
    @State private var date: Date
    @State private var note: String
    @State private var accountID: UUID?
    @State private var transferAccountID: UUID?
    @State private var categoryID: UUID?
    @State private var validationMessage: String?
    @FocusState private var focusedField: FocusedField?

    private enum FocusedField: Hashable {
        case amount
        case note
    }

    init(
        transaction: FinanceTransaction? = nil,
        initialType: TransactionType? = nil,
        initialAccountID: UUID? = nil,
        initialTransferAccountID: UUID? = nil,
        initialAmount: Decimal? = nil
    ) {
        self.transaction = transaction
        _type = State(initialValue: transaction?.type ?? initialType ?? .expense)
        _amountText = State(initialValue: Self.formatAmount(transaction?.amount ?? initialAmount))
        _date = State(initialValue: min(transaction?.date ?? .now, .now))
        _note = State(initialValue: transaction?.note ?? "")
        _accountID = State(initialValue: transaction?.account?.id ?? initialAccountID)
        _transferAccountID = State(initialValue: transaction?.transferAccount?.id ?? initialTransferAccountID)
        _categoryID = State(initialValue: transaction?.category?.id)
    }

    private var activeAccounts: [Account] {
        accounts.filter { !$0.isArchived }
    }

    private var selectableAccounts: [Account] {
        var result = activeAccounts
        let existingIDs = Set(result.map(\.id))
        let linkedArchivedAccounts = [transaction?.account, transaction?.transferAccount]
            .compactMap { $0 }
            .filter { !existingIDs.contains($0.id) }
        result.append(contentsOf: linkedArchivedAccounts)
        return result
    }

    private var destinationAccounts: [Account] {
        selectableAccounts.filter { $0.id != accountID }
    }

    private var availableCategories: [Category] {
        let expectedType: CategoryType = type == .income ? .income : .expense
        var result = categories.filter { !$0.isArchived && $0.type == expectedType }

        if let existingCategory = transaction?.category,
           existingCategory.type == expectedType,
           !result.contains(where: { $0.id == existingCategory.id }) {
            result.append(existingCategory)
        }
        return result
    }

    private var selectedAccount: Account? {
        guard let accountID else { return nil }
        return selectableAccounts.first { $0.id == accountID }
    }

    private var selectedTransferAccount: Account? {
        guard let transferAccountID else { return nil }
        return selectableAccounts.first { $0.id == transferAccountID }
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
        selectedAccount?.currencyCode ?? transaction?.account?.currencyCode ?? baseCurrency
    }

    private var currentCurrencySymbol: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currentCurrencyCode
        formatter.locale = .current
        return formatter.currencySymbol ?? currentCurrencyCode
    }

    private var screenTitle: String {
        if transaction != nil {
            return type == .transfer ? "Uredi prenos" : "Uredi transakcijo"
        }
        return type == .transfer ? "Prenos med računi" : "Nova transakcija"
    }

    private var minimumAllowedDate: Date {
        var starts: [Date] = []

        if let selectedAccount {
            starts.append(selectedAccount.createdAt)
        }
        if type == .transfer, let selectedTransferAccount {
            starts.append(selectedTransferAccount.createdAt)
        }

        guard let latestStart = starts.max() else {
            return .distantPast
        }

        let startOfDay = Calendar.current.startOfDay(for: latestStart)
        return min(startOfDay, Date.now)
    }

    private var saveIsDisabled: Bool {
        if selectableAccounts.isEmpty {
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
                        metadataCard
                        transferHint
                    } else {
                        transactionDetailsCard
                    }

                    if activeAccounts.isEmpty && transaction == nil {
                        warningCard(
                            text: "Najprej dodaj vsaj en račun v Nastavitve → Računi."
                        )
                    } else if type == .transfer && destinationAccounts.isEmpty {
                        warningCard(
                            text: "Za prenos med računi potrebuješ vsaj dva računa."
                        )
                    } else if type != .transfer && availableCategories.isEmpty {
                        warningCard(
                            text: "Za to vrsto transakcije najprej dodaj kategorijo v Nastavitve → Kategorije."
                        )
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
                "Transakcije ni mogoče shraniti",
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
                selectRememberedCategoryIfNeeded()

                if transaction == nil {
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
                    selectRememberedCategoryIfNeeded()
                } else if transferAccountID == accountID {
                    transferAccountID = nil
                }

                clampDateToAllowedRange()
            }
            .onChange(of: accountID) { _, newAccountID in
                if type == .transfer, transferAccountID == newAccountID {
                    transferAccountID = nil
                }
                clampDateToAllowedRange()
            }
            .onChange(of: transferAccountID) { _, _ in
                clampDateToAllowedRange()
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
            Text(amountCaption)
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

            Text("Tapni znesek za hiter vnos")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
    }

    private var amountCaption: String {
        switch type {
        case .expense: "Znesek odhodka"
        case .income: "Znesek prihodka"
        case .transfer: "Znesek prenosa"
        }
    }

    private var transactionDetailsCard: some View {
        editorCard {
            accountMenu(title: "Račun", selection: $accountID, accounts: selectableAccounts)

            editorDivider

            categoryMenu

            editorDivider

            dateRow

            editorDivider

            noteRow
        }
    }

    private var transferAccountsCard: some View {
        editorCard {
            accountMenu(title: "Iz računa", selection: $accountID, accounts: selectableAccounts)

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

    private var metadataCard: some View {
        editorCard {
            dateRow

            editorDivider

            noteRow
        }
    }

    private var transferHint: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)

            Text("Prenos spremeni stanje obeh računov, ne pa prihodkov ali odhodkov.")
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

    private var dateRow: some View {
        HStack(spacing: 12) {
            CategoryIconBadge(
                systemImage: "calendar",
                color: accentColor,
                size: 34,
                cornerRadius: 10
            )

            Text("Datum")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer(minLength: 12)

            DatePicker(
                "Datum",
                selection: $date,
                in: minimumAllowedDate...Date.now,
                displayedComponents: [.date]
            )
            .labelsHidden()
            .datePickerStyle(.compact)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var noteRow: some View {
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

            TextField("Neobvezno", text: $note, axis: .vertical)
                .multilineTextAlignment(.leading)
                .lineLimit(1...3)
                .focused($focusedField, equals: .note)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var editorDivider: some View {
        Divider()
            .padding(.leading, 60)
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
                accent: selected.map { accountAccent(for: $0.type) } ?? accentColor,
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

    private func accountAccent(for type: AccountType) -> Color {
        switch type {
        case .checking: .blue
        case .savings: .teal
        case .cash: .orange
        case .investments: .purple
        case .other: .gray
        }
    }

    private func clampDateToAllowedRange() {
        if date < minimumAllowedDate {
            date = minimumAllowedDate
        }
        if date > .now {
            date = .now
        }
    }

    private func selectRememberedCategoryIfNeeded() {
        guard transaction == nil, type != .transfer, categoryID == nil else { return }

        let storedID = type == .income ? lastIncomeCategoryID : lastExpenseCategoryID
        guard let id = UUID(uuidString: storedID),
              availableCategories.contains(where: { $0.id == id }) else {
            return
        }

        categoryID = id
    }

    private func rememberCategory(_ category: Category?) {
        guard let category else { return }

        switch category.type {
        case .expense:
            lastExpenseCategoryID = category.id.uuidString
        case .income:
            lastIncomeCategoryID = category.id.uuidString
        }
    }

    private func selectDefaultAccountIfNeeded() {
        guard transaction == nil, accountID == nil else { return }

        // For a prefilled transfer (for example, funding a broker account),
        // never auto-select the destination as the source account.
        let eligibleAccounts = activeAccounts.filter { account in
            type != .transfer || account.id != transferAccountID
        }

        if !defaultTransactionAccountID.isEmpty,
           let configuredAccount = eligibleAccounts.first(where: {
               $0.id.uuidString == defaultTransactionAccountID
           }) {
            accountID = configuredAccount.id
            return
        }

        if let checkingAccount = eligibleAccounts.first(where: { $0.type == .checking }) {
            accountID = checkingAccount.id
            return
        }

        accountID = eligibleAccounts.first?.id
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

        guard date <= .now else {
            validationMessage = "Datum transakcije ne more biti v prihodnosti."
            return
        }

        guard let accountID,
              let account = selectableAccounts.first(where: { $0.id == accountID }) else {
            validationMessage = "Izberi račun."
            return
        }

        let calendar = Calendar.current
        let transactionDay = calendar.startOfDay(for: date)
        let accountStartDay = calendar.startOfDay(for: account.createdAt)
        guard transactionDay >= accountStartDay else {
            validationMessage = "Datum ne more biti pred začetkom računa \"\(account.name)\"."
            return
        }

        var transferAccount: Account?
        var category: Category?

        if type == .transfer {
            guard let transferAccountID,
                  let selectedTransfer = selectableAccounts.first(where: { $0.id == transferAccountID }) else {
                validationMessage = "Izberi ciljni račun."
                return
            }

            guard selectedTransfer.id != account.id else {
                validationMessage = "Izvorni in ciljni račun ne smeta biti ista."
                return
            }

            let transferStartDay = calendar.startOfDay(for: selectedTransfer.createdAt)
            guard transactionDay >= transferStartDay else {
                validationMessage = "Datum ne more biti pred začetkom računa \"\(selectedTransfer.name)\"."
                return
            }

            transferAccount = selectedTransfer
        } else {
            guard let categoryID,
                  let selectedCategory = availableCategories.first(where: { $0.id == categoryID }) else {
                validationMessage = "Izberi kategorijo."
                return
            }
            category = selectedCategory
        }

        if let transaction {
            transaction.type = type
            transaction.amount = amount.magnitude
            transaction.date = date
            transaction.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            transaction.account = account
            transaction.transferAccount = transferAccount
            transaction.category = category
            transaction.updatedAt = .now
        } else {
            modelContext.insert(
                FinanceTransaction(
                    type: type,
                    amount: amount.magnitude,
                    date: date,
                    note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                    account: account,
                    transferAccount: transferAccount,
                    category: category
                )
            )
        }

        do {
            try modelContext.save()
            rememberCategory(category)
            dismiss()
        } catch {
            modelContext.rollback()
            validationMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }
}
