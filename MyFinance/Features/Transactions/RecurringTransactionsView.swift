import SwiftData
import SwiftUI

struct RecurringTransactionsView: View {
  @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false
  @Environment(\.modelContext) private var modelContext
  @Query(sort: \RecurringTransaction.nextDueDate) private var recurringTransactions:
    [RecurringTransaction]
  @State private var showNewRecurringTransaction = false
  @State private var editingRecurringTransaction: RecurringTransaction?
  @State private var ruleToSkip: RecurringTransaction?
  @State private var ruleToDelete: RecurringTransaction?
  @State private var statusMessage: String?
  private var dueRules: [RecurringTransaction] {
    RecurringTransactionService.dueRules(recurringTransactions)
  }
  private var plannedRules: [RecurringTransaction] {
    recurringTransactions
      .filter { $0.isActive && !RecurringTransactionService.isDue($0) }
      .sorted { $0.nextDueDate < $1.nextDueDate }
  }
  private var pausedRules: [RecurringTransaction] {
    recurringTransactions
      .filter { !$0.isActive }
      .sorted { $0.nextDueDate < $1.nextDueDate }
  }
  var body: some View {
    List {
      if recurringTransactions.isEmpty {
        EmptyStateView(
          systemImage: "repeat.circle",
          title: "Ni ponavljajočih transakcij",
          message: "Dodaj plačo, naročnino, najemnino ali drug dogodek, ki se redno ponavlja."
        )
        .listRowSeparator(.hidden)
      } else {
        dueSection
        plannedSection
        pausedSection
      }
    }
    .navigationTitle("Ponavljajoče")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button {
          showNewRecurringTransaction = true
        } label: {
          Image(systemName: "plus")
        }
        .accessibilityLabel("Dodaj ponavljajočo transakcijo")
      }
    }
    .sheet(isPresented: $showNewRecurringTransaction) {
      RecurringTransactionEditorView()
    }
    .sheet(item: $editingRecurringTransaction) { rule in
      RecurringTransactionEditorView(recurringTransaction: rule)
    }
    .confirmationDialog(
      "Preskoči to ponovitev?",
      isPresented: Binding(
        get: { ruleToSkip != nil },
        set: { if !$0 { ruleToSkip = nil } }
      ),
      titleVisibility: .visible
    ) {
      Button("Preskoči ponovitev") {
        if let ruleToSkip {
          skip(ruleToSkip)
        }
      }
      Button("Prekliči", role: .cancel) {
        ruleToSkip = nil
      }
    } message: {
      Text("Transakcija ne bo ustvarjena. Razpored se bo samo premaknil na naslednji datum.")
    }
    .confirmationDialog(
      "Izbriši ponavljajočo transakcijo?",
      isPresented: Binding(
        get: { ruleToDelete != nil },
        set: { if !$0 { ruleToDelete = nil } }
      ),
      titleVisibility: .visible
    ) {
      Button("Izbriši", role: .destructive) {
        if let ruleToDelete {
          delete(ruleToDelete)
        }
      }
      Button("Prekliči", role: .cancel) {
        ruleToDelete = nil
      }
    } message: {
      Text("Že potrjene transakcije bodo ostale shranjene.")
    }
    .alert(
      "Spremembe ni bilo mogoče dokončati",
      isPresented: Binding(
        get: { statusMessage != nil },
        set: { if !$0 { statusMessage = nil } }
      )
    ) {
      Button("V redu", role: .cancel) {
        statusMessage = nil
      }
    } message: {
      Text(statusMessage ?? "")
    }
  }
  @ViewBuilder
  private var dueSection: some View {
    if !dueRules.isEmpty {
      Section {
        ForEach(dueRules) { rule in
          dueCard(rule)
            .listRowInsets(
              EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16)
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
      } header: {
        HStack {
          Text("Za potrditev")
          Spacer()
          Text("\(dueRules.count)")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
        }
      } footer: {
        Text("Potrdi samo transakcije, ki so se dejansko zgodile. Nič se ne knjiži samodejno.")
      }
    }
  }
  @ViewBuilder
  private var plannedSection: some View {
    if !plannedRules.isEmpty {
      Section("Načrtovano") {
        ForEach(plannedRules) { rule in
          ruleRow(rule)
            .contentShape(Rectangle())
            .onTapGesture {
              editingRecurringTransaction = rule
            }
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
              Button {
                setActive(false, for: rule)
              } label: {
                Label("Zaustavi", systemImage: "pause")
              }
              .tint(.orange)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
              Button(role: .destructive) {
                ruleToDelete = rule
              } label: {
                Label("Izbriši", systemImage: "trash")
              }
            }
        }
      }
    }
  }
  @ViewBuilder
  private var pausedSection: some View {
    if !pausedRules.isEmpty {
      Section("Zaustavljeno") {
        ForEach(pausedRules) { rule in
          ruleRow(rule)
            .opacity(0.65)
            .contentShape(Rectangle())
            .onTapGesture {
              editingRecurringTransaction = rule
            }
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
              Button {
                setActive(true, for: rule)
              } label: {
                Label("Aktiviraj", systemImage: "play")
              }
              .tint(.green)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
              Button(role: .destructive) {
                ruleToDelete = rule
              } label: {
                Label("Izbriši", systemImage: "trash")
              }
            }
        }
      }
    }
  }
  private func dueCard(_ rule: RecurringTransaction) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      Button {
        editingRecurringTransaction = rule
      } label: {
        VStack(alignment: .leading, spacing: 12) {
          HStack(alignment: .top, spacing: 12) {
            CategoryIconBadge(
              systemImage: icon(for: rule),
              color: accentColor(for: rule),
              size: 42,
              cornerRadius: 12
            )
            VStack(alignment: .leading, spacing: 4) {
              Text(rule.displayTitle)
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
              Text(rule.frequency.title)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(amountText(for: rule))
              .font(.body.weight(.semibold))
              .foregroundStyle(amountColor(for: rule.type))
              .lineLimit(1)
          }
          HStack(spacing: 8) {
            statusPill(for: rule)
            if let account = rule.account {
              Label(account.name, systemImage: "creditcard")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
          }
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      if let issue = RecurringTransactionService.validationIssue(for: rule) {
        Label(issue, systemImage: "exclamationmark.triangle.fill")
          .font(.caption)
          .foregroundStyle(.orange)
      }
      Divider()
      HStack(spacing: 10) {
        Button {
          confirm(rule)
        } label: {
          Label("Potrdi", systemImage: "checkmark")
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .disabled(RecurringTransactionService.validationIssue(for: rule) != nil)
        Button {
          ruleToSkip = rule
        } label: {
          Text("Preskoči")
            .font(.subheadline.weight(.medium))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
      }
      .controlSize(.regular)
    }
    .padding(16)
    .background {
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .fill(.background)
    }
    .overlay {
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .stroke(.separator.opacity(0.22), lineWidth: 1)
    }
    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
      Button(role: .destructive) {
        ruleToDelete = rule
      } label: {
        Label("Izbriši", systemImage: "trash")
      }
    }
  }
  private func ruleRow(_ rule: RecurringTransaction) -> some View {
    HStack(spacing: 12) {
      CategoryIconBadge(
        systemImage: icon(for: rule),
        color: accentColor(for: rule),
        size: 40,
        cornerRadius: 12
      )
      VStack(alignment: .leading, spacing: 4) {
        Text(rule.displayTitle)
          .font(.body.weight(.medium))
          .foregroundStyle(.primary)
          .lineLimit(1)
        HStack(spacing: 6) {
          Text(rule.frequency.title)
          Text("•")
          Text("Naslednjič \(formattedDate(rule.nextDueDate))")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
      }
      Spacer(minLength: 12)
      Text(amountText(for: rule))
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(amountColor(for: rule.type))
        .lineLimit(1)
    }
    .padding(.vertical, 3)
  }
  private func statusPill(for rule: RecurringTransaction) -> some View {
    HStack(spacing: 5) {
      Image(systemName: "clock")
        .font(.caption2.weight(.semibold))
      Text(dueDateText(for: rule.nextDueDate))
        .font(.caption.weight(.medium))
    }
    .foregroundStyle(dueStatusColor(for: rule.nextDueDate))
    .padding(.horizontal, 9)
    .padding(.vertical, 5)
    .background {
      Capsule()
        .fill(dueStatusColor(for: rule.nextDueDate).opacity(0.12))
    }
  }
  private func confirm(_ rule: RecurringTransaction) {
    do {
      try RecurringTransactionService.confirmNextOccurrence(
        for: rule,
        context: modelContext
      )
    } catch {
      statusMessage = error.localizedDescription
    }
  }
  private func skip(_ rule: RecurringTransaction) {
    do {
      try RecurringTransactionService.skipNextOccurrence(
        for: rule,
        context: modelContext
      )
      ruleToSkip = nil
    } catch {
      ruleToSkip = nil
      statusMessage = error.localizedDescription
    }
  }
  private func setActive(_ active: Bool, for rule: RecurringTransaction) {
    rule.isActive = active
    rule.updatedAt = .now
    do {
      try modelContext.save()
    } catch {
      modelContext.rollback()
      statusMessage = "Spremembe ni bilo mogoče shraniti: \(error.localizedDescription)"
    }
  }
  private func delete(_ rule: RecurringTransaction) {
    modelContext.delete(rule)
    do {
      try modelContext.save()
      ruleToDelete = nil
    } catch {
      modelContext.rollback()
      ruleToDelete = nil
      statusMessage = "Brisanje ni uspelo: \(error.localizedDescription)"
    }
  }
  private func icon(for rule: RecurringTransaction) -> String {
    rule.category?.icon ?? rule.type.systemImage
  }
  // Same presentation rule as TransactionRow: category color first,
  // otherwise fall back to the account color.
  private func accentColor(for rule: RecurringTransaction) -> Color {
    if let category = rule.category {
      return category.displayColor
    }
    return rule.account?.displayColor ?? Color.gray
  }
  private func amountColor(for type: TransactionType) -> Color {
    guard !amountsHidden else { return .secondary }

    switch type {
    case .expense:
      return .red
    case .income:
      return .green
    case .transfer:
      return .primary
    }
  }
  private func dueStatusColor(for date: Date) -> Color {
    let calendar = Calendar.current
    let dueDay = calendar.startOfDay(for: date)
    let today = calendar.startOfDay(for: .now)
    return dueDay < today ? .orange : .secondary
  }
  private func amountText(for rule: RecurringTransaction) -> String {
    guard !amountsHidden else { return "••••••" }

    let currencyCode = rule.account?.currencyCode ?? "EUR"
    let amount = MoneyFormatter.string(rule.amount, currencyCode: currencyCode)
    switch rule.type {
    case .expense:
      return "−\(amount)"
    case .income:
      return "+\(amount)"
    case .transfer:
      return amount
    }
  }
  private func formattedDate(_ date: Date) -> String {
    date.formatted(date: .abbreviated, time: .omitted)
  }
  private func dueDateText(for date: Date) -> String {
    let calendar = Calendar.current
    let dueDay = calendar.startOfDay(for: date)
    let today = calendar.startOfDay(for: .now)
    if dueDay == today {
      return "Danes"
    }
    let days = calendar.dateComponents([.day], from: dueDay, to: today).day ?? 0
    if days == 1 {
      return "Včeraj"
    }
    if days > 1 {
      return "Zamuja \(days) dni"
    }
    return formattedDate(date)
  }
}
