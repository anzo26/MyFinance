import SwiftData
import SwiftUI

struct TransactionsView: View {
  @Environment(\.modelContext) private var modelContext
  @Query(sort: \FinanceTransaction.date, order: .reverse) private var transactions:
    [FinanceTransaction]
  @Query(sort: \Account.sortOrder) private var accounts: [Account]
  @Query(sort: \RecurringTransaction.nextDueDate) private var recurringTransactions:
    [RecurringTransaction]

  @State private var searchText = ""
  @State private var typeFilter: TransactionType?
  @State private var accountFilterID: UUID?
  @State private var editingTransaction: FinanceTransaction?
  @State private var groupingMode: TransactionGroupingMode = .day
  @State private var showAccountFilter = false
  @State private var persistenceErrorMessage: String?

  private var filteredTransactions: [FinanceTransaction] {
    transactions.filter { transaction in
      if let typeFilter, transaction.type != typeFilter { return false }

      if let accountFilterID,
        transaction.account?.id != accountFilterID,
        transaction.transferAccount?.id != accountFilterID
      {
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

  private var selectedAccountFilter: Account? {
    guard let accountFilterID else { return nil }
    return accounts.first { $0.id == accountFilterID }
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
                typeFilter = nil
              }
              ForEach(TransactionType.allCases) { type in
                FilterChip(title: type.title, selected: typeFilter == type) {
                  typeFilter = type
                }
              }
            }
          }
          .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        }

        if filteredTransactions.isEmpty {
          EmptyStateView(
            systemImage: "list.bullet.rectangle",
            title: "Ni transakcij",
            message: transactions.isEmpty
              ? "Uporabi gumb + in dodaj prvi prihodek, odhodek ali prenos."
              : "Za izbrane filtre ni rezultatov."
          )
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
            showAccountFilter.toggle()
          } label: {
            Image(
              systemName: accountFilterID == nil
                ? "line.3.horizontal.decrease.circle"
                : "line.3.horizontal.decrease.circle.fill"
            )
            .foregroundStyle(selectedAccountFilter?.displayColor ?? Color.accentColor)
          }
          .accessibilityLabel("Filter računov")
          .popover(isPresented: $showAccountFilter, arrowEdge: .top) {
            accountFilterPopover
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
    }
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

  private var accountFilterPopover: some View {
    VStack(spacing: 0) {
      HStack {
        Text("Filter računov")
          .font(.headline)
        Spacer()
      }
      .padding(.horizontal, 16)
      .padding(.top, 14)
      .padding(.bottom, 10)

      Divider()

      ScrollView {
        LazyVStack(spacing: 4) {
          Button {
            accountFilterID = nil
            showAccountFilter = false
          } label: {
            HStack(spacing: 12) {
              CategoryIconBadge(
                systemImage: "tray.full",
                color: .gray,
                size: 38,
                cornerRadius: 11
              )

              Text("Vsi računi")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)

              Spacer(minLength: 12)

              if accountFilterID == nil {
                Image(systemName: "checkmark.circle.fill")
                  .font(.title3)
                  .foregroundStyle(.gray)
              }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
              Color.gray.opacity(accountFilterID == nil ? 0.10 : 0.001),
              in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
          }
          .buttonStyle(.plain)

          ForEach(filterAccounts) { account in
            Button {
              accountFilterID = account.id
              showAccountFilter = false
            } label: {
              accountFilterRow(account)
            }
            .buttonStyle(.plain)
          }
        }
        .padding(8)
      }
    }
    .frame(width: 320)
    .frame(maxHeight: 420)
  }

  private func accountFilterRow(_ account: Account) -> some View {
    HStack(spacing: 12) {
      AccountIconBadge(
        account: account,
        size: 38,
        cornerRadius: 11
      )

      VStack(alignment: .leading, spacing: 2) {
        Text(account.name)
          .font(.subheadline.weight(.medium))
          .foregroundStyle(.primary)
          .lineLimit(1)

        HStack(spacing: 5) {
          Text(account.type.title)
          if account.isArchived {
            Text("•")
            Text("Arhiviran")
          }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
      }

      Spacer(minLength: 12)

      if accountFilterID == account.id {
        Image(systemName: "checkmark.circle.fill")
          .font(.title3)
          .foregroundStyle(account.displayColor)
      }
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .opacity(account.isArchived ? 0.72 : 1)
    .background(
      account.displayColor.opacity(accountFilterID == account.id ? 0.10 : 0.001),
      in: RoundedRectangle(cornerRadius: 12, style: .continuous)
    )
  }

  private func delete(_ transaction: FinanceTransaction) {
    modelContext.delete(transaction)
    do {
      try modelContext.save()
    } catch {
      modelContext.rollback()
      persistenceErrorMessage = "Brisanje ni uspelo: \(error.localizedDescription)"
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
