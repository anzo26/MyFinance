import SwiftData
import SwiftUI

struct TransactionFilterRequest: Equatable {
  let categoryID: UUID
  let type: TransactionType
  let startDate: Date
  let endDate: Date
  let periodTitle: String
}

struct TransactionsView: View {
  @Environment(\.modelContext) private var modelContext
  @Query(sort: \FinanceTransaction.date, order: .reverse) private var transactions:
    [FinanceTransaction]
  @Query(sort: \Account.sortOrder) private var accounts: [Account]
  @Query(sort: [SortDescriptor(\Category.typeRawValue), SortDescriptor(\Category.sortOrder)])
  private var categories: [Category]
  @Query(sort: \RecurringTransaction.nextDueDate) private var recurringTransactions:
    [RecurringTransaction]

  @Binding private var filterRequest: TransactionFilterRequest?
  private let onAddTransaction: () -> Void

  @State private var searchText = ""
  @State private var typeFilter: TransactionType?
  @State private var accountFilterID: UUID?
  @State private var categoryFilterID: UUID?
  @State private var periodFilterStart: Date?
  @State private var periodFilterEnd: Date?
  @State private var periodFilterTitle: String?
  @State private var editingTransaction: FinanceTransaction?
  @State private var groupingMode: TransactionGroupingMode = .day
  @State private var showFilters = false
  @State private var persistenceErrorMessage: String?
  @State private var deletedTransactionSnapshot: DeletedTransactionSnapshot?

  init(
    filterRequest: Binding<TransactionFilterRequest?> = .constant(nil),
    onAddTransaction: @escaping () -> Void = {}
  ) {
    _filterRequest = filterRequest
    self.onAddTransaction = onAddTransaction
  }

  private var filteredTransactions: [FinanceTransaction] {
    transactions.filter { transaction in
      if let typeFilter, transaction.type != typeFilter { return false }

      if let accountFilterID,
        transaction.account?.id != accountFilterID,
        transaction.transferAccount?.id != accountFilterID
      {
        return false
      }

      if let categoryFilterID, transaction.category?.id != categoryFilterID {
        return false
      }

      if let periodFilterStart, transaction.date < periodFilterStart {
        return false
      }

      if let periodFilterEnd, transaction.date > periodFilterEnd {
        return false
      }

      guard !searchText.isEmpty else { return true }
      let haystack = [
        transaction.note,
        transaction.category?.name ?? "",
        transaction.account?.name ?? "",
        transaction.transferAccount?.name ?? "",
      ].joined(separator: " ")
      return haystack.localizedCaseInsensitiveContains(searchText)
    }
  }

  private var groupedTransactions: [(date: Date, transactions: [FinanceTransaction])] {
    let calendar = Calendar.current
    let groups = Dictionary(grouping: filteredTransactions) { transaction in
      groupingDate(for: transaction.date, calendar: calendar)
    }

    return
      groups
      .map { (date: $0.key, transactions: $0.value.sorted { $0.date > $1.date }) }
      .sorted { $0.date > $1.date }
  }

  private var filterAccounts: [Account] {
    accounts.sorted { lhs, rhs in
      if lhs.isArchived != rhs.isArchived {
        return !lhs.isArchived
      }
      if lhs.sortOrder == rhs.sortOrder {
        return lhs.createdAt < rhs.createdAt
      }
      return lhs.sortOrder < rhs.sortOrder
    }
  }

  private var filterCategories: [Category] {
    categories.sorted { lhs, rhs in
      if lhs.isArchived != rhs.isArchived {
        return !lhs.isArchived
      }
      if lhs.typeRawValue != rhs.typeRawValue {
        return lhs.typeRawValue < rhs.typeRawValue
      }
      if lhs.sortOrder != rhs.sortOrder {
        return lhs.sortOrder < rhs.sortOrder
      }
      return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }
  }

  private var selectedAccountFilter: Account? {
    guard let accountFilterID else { return nil }
    return accounts.first { $0.id == accountFilterID }
  }

  private var selectedCategoryFilter: Category? {
    guard let categoryFilterID else { return nil }
    return categories.first { $0.id == categoryFilterID }
  }

  private var hasDetailFilters: Bool {
    accountFilterID != nil || categoryFilterID != nil || periodFilterStart != nil || periodFilterEnd != nil
  }

  private var pendingRecurringCount: Int {
    RecurringTransactionService.dueRules(recurringTransactions).count
  }

  var body: some View {
    NavigationStack {
      List {
        Section {
          Picker("Prikaz", selection: $groupingMode) {
            ForEach(TransactionGroupingMode.allCases) { mode in
              Text(mode.title).tag(mode)
            }
          }
          .pickerStyle(.segmented)

          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
              FilterChip(title: "Vse", selected: typeFilter == nil) {
                detachExternalFilter()
                typeFilter = nil
              }
              ForEach(TransactionType.allCases) { type in
                FilterChip(title: type.title, selected: typeFilter == type) {
                  detachExternalFilter()
                  typeFilter = type
                }
              }
            }
          }
          .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: hasDetailFilters ? 4 : 8, trailing: 16))

          if hasDetailFilters {
            activeFiltersRow
              .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
          }
        }

        if filteredTransactions.isEmpty {
          VStack(spacing: 0) {
            EmptyStateView(
              systemImage: "list.bullet.rectangle",
              title: transactions.isEmpty ? "Še ni transakcij" : "Ni rezultatov",
              message: transactions.isEmpty
                ? (accounts.contains(where: { !$0.isArchived })
                    ? "Dodaj prvi prihodek, odhodek ali prenos."
                    : "Najprej dodaj račun v Nastavitvah, nato lahko začneš vnašati transakcije.")
                : "Poskusi spremeniti iskanje ali filtre."
            )

            if transactions.isEmpty && accounts.contains(where: { !$0.isArchived }) {
              Button {
                onAddTransaction()
              } label: {
                Label("Dodaj transakcijo", systemImage: "plus")
                  .frame(maxWidth: .infinity)
              }
              .buttonStyle(.borderedProminent)
              .padding(.horizontal, 16)
              .padding(.bottom, 18)
            } else if !transactions.isEmpty {
              Button("Ponastavi filtre") {
                searchText = ""
                clearDetailFilters()
              }
              .font(.subheadline.weight(.semibold))
              .padding(.bottom, 18)
            }
          }
          .listRowSeparator(.hidden)
        } else {
          ForEach(groupedTransactions, id: \.date) { group in
            Section {
              ForEach(group.transactions) { transaction in
                Button {
                  editingTransaction = transaction
                } label: {
                  TransactionRow(transaction: transaction)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing) {
                  Button(role: .destructive) {
                    delete(transaction)
                  } label: {
                    Label("Izbriši", systemImage: "trash")
                  }
                }
              }
            } header: {
              Text(sectionTitle(for: group.date))
            }
          }
        }
      }
      .navigationTitle("Transakcije")
      .searchable(
        text: $searchText,
        placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Išči transakcije"
      )
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          NavigationLink {
            RecurringTransactionsView()
          } label: {
            recurringToolbarIcon
          }
          .accessibilityLabel("Ponavljajoče transakcije")
          .accessibilityValue(
            pendingRecurringCount > 0
              ? "\(pendingRecurringCount) za potrditev"
              : "Ni transakcij za potrditev"
          )
        }

        ToolbarItem(placement: .topBarTrailing) {
          Button {
            showFilters.toggle()
          } label: {
            Image(
              systemName: hasDetailFilters
                ? "line.3.horizontal.decrease.circle.fill"
                : "line.3.horizontal.decrease.circle"
            )
            .foregroundStyle(filterAccentColor)
          }
          .accessibilityLabel("Filtri transakcij")
          .popover(isPresented: $showFilters, arrowEdge: .top) {
            filtersPopover
              .presentationCompactAdaptation(.popover)
          }
        }
      }
      .sheet(item: $editingTransaction) { transaction in
        TransactionEditorView(transaction: transaction)
      }
      .alert(
        "Transakcije ni mogoče izbrisati",
        isPresented: Binding(
          get: { persistenceErrorMessage != nil },
          set: { if !$0 { persistenceErrorMessage = nil } }
        )
      ) {
        Button("V redu", role: .cancel) { persistenceErrorMessage = nil }
      } message: {
        Text(persistenceErrorMessage ?? "")
      }
      .task {
        applyFilterRequest(filterRequest)
      }
      .onChange(of: filterRequest) { _, request in
        applyFilterRequest(request)
      }
      .safeAreaInset(edge: .bottom) {
        if deletedTransactionSnapshot != nil {
          undoDeleteBar
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
      }
      .animation(.easeInOut(duration: 0.2), value: deletedTransactionSnapshot?.id)
    }
  }

  private var undoDeleteBar: some View {
    HStack(spacing: 12) {
      Image(systemName: "trash")
        .foregroundStyle(.secondary)

      Text("Transakcija izbrisana")
        .font(.subheadline.weight(.medium))

      Spacer(minLength: 8)

      Button("Razveljavi") {
        restoreDeletedTransaction()
      }
      .font(.subheadline.weight(.semibold))
    }
    .padding(.horizontal, 14)
    .frame(minHeight: 50)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
  }

  private var recurringToolbarIcon: some View {
    ZStack(alignment: .topTrailing) {
      Image(systemName: "repeat.circle")
        .font(.body)
        .frame(width: 30, height: 30)

      if pendingRecurringCount > 0 {
        Text(pendingRecurringCount > 9 ? "9+" : "\(pendingRecurringCount)")
          .font(.system(size: 9, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
          .padding(.horizontal, pendingRecurringCount > 9 ? 4 : 3)
          .frame(minWidth: 14, minHeight: 14)
          .background(Color.red, in: Capsule())
          .offset(x: 6, y: -3)
      }
    }
    .frame(width: 34, height: 34)
  }

  private var activeFiltersRow: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        if let account = selectedAccountFilter {
          ActiveFilterChip(
            title: account.name,
            systemImage: "creditcard",
            tint: account.displayColor
          ) {
            detachExternalFilter()
            accountFilterID = nil
          }
        }

        if let category = selectedCategoryFilter {
          ActiveFilterChip(
            title: category.name,
            systemImage: category.icon,
            tint: category.displayColor
          ) {
            detachExternalFilter()
            categoryFilterID = nil
          }
        }

        if let periodFilterTitle {
          ActiveFilterChip(
            title: periodFilterTitle,
            systemImage: "calendar",
            tint: .secondary
          ) {
            detachExternalFilter()
            clearPeriodFilter()
          }
        }
      }
    }
  }

  private var filterAccentColor: Color {
    if let selectedCategoryFilter {
      return selectedCategoryFilter.displayColor
    }
    if let selectedAccountFilter {
      return selectedAccountFilter.displayColor
    }
    return Color.accentColor
  }

  private var filtersPopover: some View {
    VStack(spacing: 0) {
      HStack {
        Text("Filtri")
          .font(.headline)
        Spacer()

        if hasDetailFilters {
          Button("Ponastavi") {
            clearDetailFilters()
            showFilters = false
          }
          .font(.subheadline.weight(.medium))
        }
      }
      .padding(.horizontal, 16)
      .padding(.top, 14)
      .padding(.bottom, 10)

      Divider()

      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          filterSectionTitle("Račun")
          filterChoice(
            title: "Vsi računi",
            subtitle: nil,
            systemImage: "tray.full",
            color: .gray,
            selected: accountFilterID == nil
          ) {
            detachExternalFilter()
            accountFilterID = nil
          }

          ForEach(filterAccounts) { account in
            filterChoice(
              title: account.name,
              subtitle: account.isArchived ? "\(account.type.title) · Arhiviran" : account.type.title,
              systemImage: account.type.systemImage,
              color: account.displayColor,
              selected: accountFilterID == account.id
            ) {
              detachExternalFilter()
              accountFilterID = account.id
            }
          }

          Divider()

          filterSectionTitle("Kategorija")
          filterChoice(
            title: "Vse kategorije",
            subtitle: nil,
            systemImage: "tag",
            color: .gray,
            selected: categoryFilterID == nil
          ) {
            detachExternalFilter()
            categoryFilterID = nil
          }

          ForEach(filterCategories) { category in
            filterChoice(
              title: category.name,
              subtitle: category.isArchived ? "\(category.type.title) · Arhivirana" : category.type.title,
              systemImage: category.icon,
              color: category.displayColor,
              selected: categoryFilterID == category.id
            ) {
              detachExternalFilter()
              categoryFilterID = category.id
              typeFilter = category.type == .income ? .income : .expense
            }
          }

          if let periodFilterTitle {
            Divider()
            filterSectionTitle("Obdobje")
            filterChoice(
              title: periodFilterTitle,
              subtitle: "Preneseno iz Napredka",
              systemImage: "calendar",
              color: .secondary,
              selected: true
            ) {
              detachExternalFilter()
              clearPeriodFilter()
            }
          }
        }
        .padding(12)
      }
    }
    .frame(width: 330)
    .frame(maxHeight: 520)
  }

  private func filterSectionTitle(_ title: String) -> some View {
    Text(title)
      .font(.caption.weight(.semibold))
      .foregroundStyle(.secondary)
      .textCase(.uppercase)
      .padding(.horizontal, 4)
  }

  private func filterChoice(
    title: String,
    subtitle: String?,
    systemImage: String,
    color: Color,
    selected: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button {
      action()
    } label: {
      HStack(spacing: 12) {
        CategoryIconBadge(
          systemImage: systemImage,
          color: color,
          size: 38,
          cornerRadius: 11
        )

        VStack(alignment: .leading, spacing: 2) {
          Text(title)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.primary)
            .lineLimit(1)

          if let subtitle {
            Text(subtitle)
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }

        Spacer(minLength: 12)

        if selected {
          Image(systemName: "checkmark.circle.fill")
            .font(.title3)
            .foregroundStyle(color)
        }
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 7)
      .background(
        color.opacity(selected ? 0.10 : 0.001),
        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
      )
    }
    .buttonStyle(.plain)
  }

  private func applyFilterRequest(_ request: TransactionFilterRequest?) {
    guard let request else { return }
    categoryFilterID = request.categoryID
    typeFilter = request.type
    periodFilterStart = request.startDate
    periodFilterEnd = request.endDate
    periodFilterTitle = request.periodTitle
  }

  private func detachExternalFilter() {
    if filterRequest != nil {
      filterRequest = nil
    }
  }

  private func clearPeriodFilter() {
    periodFilterStart = nil
    periodFilterEnd = nil
    periodFilterTitle = nil
  }

  private func clearDetailFilters() {
    detachExternalFilter()
    typeFilter = nil
    accountFilterID = nil
    categoryFilterID = nil
    clearPeriodFilter()
  }

  private func delete(_ transaction: FinanceTransaction) {
    let snapshot = DeletedTransactionSnapshot(transaction: transaction)
    modelContext.delete(transaction)

    do {
      try modelContext.save()
      withAnimation {
        deletedTransactionSnapshot = snapshot
      }
      scheduleUndoDismissal(for: snapshot.id)
    } catch {
      modelContext.rollback()
      persistenceErrorMessage = "Brisanje ni uspelo: \(error.localizedDescription)"
    }
  }

  private func restoreDeletedTransaction() {
    guard let snapshot = deletedTransactionSnapshot else { return }

    let restored = FinanceTransaction(
      id: snapshot.id,
      type: snapshot.type,
      amount: snapshot.amount,
      date: snapshot.date,
      note: snapshot.note,
      account: snapshot.account,
      transferAccount: snapshot.transferAccount,
      category: snapshot.category,
      createdAt: snapshot.createdAt,
      updatedAt: snapshot.updatedAt
    )

    modelContext.insert(restored)
    do {
      try modelContext.save()
      withAnimation {
        deletedTransactionSnapshot = nil
      }
    } catch {
      modelContext.rollback()
      persistenceErrorMessage = "Transakcije ni bilo mogoče obnoviti: \(error.localizedDescription)"
    }
  }

  private func scheduleUndoDismissal(for id: UUID) {
    Task { @MainActor in
      try? await Task.sleep(for: .seconds(5))
      guard deletedTransactionSnapshot?.id == id else { return }
      withAnimation {
        deletedTransactionSnapshot = nil
      }
    }
  }

  private func groupingDate(for date: Date, calendar: Calendar) -> Date {
    switch groupingMode {
    case .day:
      return calendar.startOfDay(for: date)
    case .month:
      let components = calendar.dateComponents([.year, .month], from: date)
      return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    case .year:
      let components = calendar.dateComponents([.year], from: date)
      return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }
  }

  private func sectionTitle(for date: Date) -> String {
    let calendar = Calendar.current

    switch groupingMode {
    case .day:
      let dateText = numericDate(date)
      if calendar.isDateInToday(date) {
        return "Danes, \(dateText)"
      }
      if calendar.isDateInYesterday(date) {
        return "Včeraj, \(dateText)"
      }
      return dateText

    case .month:
      return date.formatted(
        .dateTime
          .month(.wide)
          .year()
          .locale(Locale(identifier: "sl_SI"))
      ).capitalized

    case .year:
      return date.formatted(
        .dateTime
          .year()
          .locale(Locale(identifier: "sl_SI"))
      )
    }
  }

  private func numericDate(_ date: Date) -> String {
    date.formatted(
      .dateTime
        .day()
        .month(.defaultDigits)
        .year()
        .locale(Locale(identifier: "sl_SI"))
    )
  }
}

private struct DeletedTransactionSnapshot {
  let id: UUID
  let type: TransactionType
  let amount: Decimal
  let date: Date
  let note: String
  let account: Account?
  let transferAccount: Account?
  let category: Category?
  let createdAt: Date
  let updatedAt: Date

  init(transaction: FinanceTransaction) {
    id = transaction.id
    type = transaction.type
    amount = transaction.amount
    date = transaction.date
    note = transaction.note
    account = transaction.account
    transferAccount = transaction.transferAccount
    category = transaction.category
    createdAt = transaction.createdAt
    updatedAt = transaction.updatedAt
  }
}

private enum TransactionGroupingMode: String, CaseIterable, Identifiable {
  case day
  case month
  case year

  var id: String { rawValue }

  var title: String {
    switch self {
    case .day: return "Dan"
    case .month: return "Mesec"
    case .year: return "Leto"
    }
  }
}

private struct FilterChip: View {
  let title: String
  let selected: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Text(title)
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(selected ? Color.accentColor : Color.secondary.opacity(0.12), in: Capsule())
        .foregroundStyle(selected ? Color.white : Color.primary)
    }
    .buttonStyle(.plain)
  }
}

private struct ActiveFilterChip: View {
  let title: String
  let systemImage: String
  let tint: Color
  let onRemove: () -> Void

  var body: some View {
    HStack(spacing: 6) {
      Image(systemName: systemImage)
        .font(.caption2.weight(.semibold))

      Text(title)
        .font(.caption.weight(.medium))
        .lineLimit(1)

      Button(action: onRemove) {
        Image(systemName: "xmark.circle.fill")
          .font(.caption)
      }
      .buttonStyle(.plain)
      .accessibilityLabel("Odstrani filter \(title)")
    }
    .foregroundStyle(tint)
    .padding(.horizontal, 10)
    .padding(.vertical, 6)
    .background(tint.opacity(0.10), in: Capsule())
  }
}
