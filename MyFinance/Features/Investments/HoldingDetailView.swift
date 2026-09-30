import Foundation
import SwiftData
import SwiftUI

struct HoldingDetailView: View {
    private struct TransactionDayGroup: Identifiable {
        let date: Date
        let transactions: [InvestmentTransaction]

        var id: Date { date }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var allHoldings: [Holding]
    @Query private var allTransactions: [InvestmentTransaction]

    let holding: Holding

    @State private var showBuy = false
    @State private var showSell = false
    @State private var showPriceEditor = false
    @State private var showHoldingEditor = false
    @State private var showDetails = false
    @State private var editingTransaction: InvestmentTransaction?
    @State private var transactionToDelete: InvestmentTransaction?
    @State private var persistenceErrorMessage: String?

    private var positionTransactions: [InvestmentTransaction] {
        InvestmentCalculator.transactions(for: holding, from: allTransactions)
    }

    private var summary: InvestmentPositionSummary? {
        try? InvestmentCalculator.positionSummary(
            for: holding,
            transactions: allTransactions
        )
    }

    private var portfolioAnalytics: InvestmentAnalyticsSnapshot? {
        try? InvestmentAnalytics.snapshot(
            holdings: allHoldings,
            transactions: allTransactions
        )
    }

    private var positionAnalytics: InvestmentPositionAnalytics? {
        portfolioAnalytics?.position(id: holding.id)
    }

    private var transactionDayGroups: [TransactionDayGroup] {
        let calendar = Calendar.current
        let descending = positionTransactions.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
            return lhs.id.uuidString > rhs.id.uuidString
        }
        let grouped = Dictionary(grouping: descending) {
            calendar.startOfDay(for: $0.date)
        }

        return grouped.keys.sorted(by: >).map { day in
            TransactionDayGroup(date: day, transactions: grouped[day] ?? [])
        }
    }

    var body: some View {
        List {
            Section {
                positionHeader
            }

            if let summary {
                Section {
                    HStack(alignment: .top, spacing: 18) {
                        compactMetric("Vloženo", value: protectedMoney(summary.remainingCostBasis))
                        compactMetric("Količina", value: protectedQuantity(summary.quantity))
                    }
                }

                Section {
                    HStack(spacing: 12) {
                        Button {
                            showBuy = true
                        } label: {
                            Label("Dodaj nakup", systemImage: "plus.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        Button {
                            showSell = true
                        } label: {
                            Label("Prodaj", systemImage: "minus.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(summary.quantity <= 0)
                    }
                    .padding(.vertical, 3)

                    Button {
                        showPriceEditor = true
                    } label: {
                        Label("Posodobi vrednost", systemImage: "arrow.triangle.2.circlepath")
                    }

                    if positionAnalytics?.isPriceStale == true {
                        Label(
                            "Vrednost ni bila posodobljena več kot \(InvestmentAnalytics.stalePriceThresholdDays) dni.",
                            systemImage: "clock.badge.exclamationmark"
                        )
                        .font(.caption)
                        .foregroundStyle(.orange)
                    }
                } footer: {
                    Text("Za običajen vnos potrebuješ samo količino in skupni znesek. My Finance ostalo izračuna sam.")
                }

                Section {
                    DisclosureGroup(isExpanded: $showDetails) {
                        metricRow("Povprečna nabavna cena", value: protectedMoney(summary.averageCostPerUnit))
                        metricRow("Trenutna cena na enoto", value: protectedMoney(holding.currentPrice))

                        if let weight = positionAnalytics?.portfolioWeightPercentage,
                           positionAnalytics?.status == .open {
                            metricRow("Delež portfelja", value: protectedPercentage(weight))
                        }

                        profitLossRow("Nerealizirano", value: summary.unrealizedProfitLoss)
                        profitLossRow("Realizirano", value: summary.realizedProfitLoss)
                        metricRow("Provizije skupaj", value: protectedMoney(summary.totalFees))

                        if let accountName = holding.account?.name {
                            metricRow("Broker / račun", value: accountName)
                        }

                        metricRow("Vrednost posodobljena", value: priceUpdatedText)

                        NavigationLink {
                            HoldingPriceHistoryView(holding: holding)
                        } label: {
                            Label("Zgodovina vrednosti", systemImage: "chart.xyaxis.line")
                        }
                    } label: {
                        Label("Več podrobnosti", systemImage: "info.circle")
                    }
                }
            } else {
                Section {
                    Label(
                        "Zgodovina pozicije je nekonsistentna. Preveri nakupe in prodaje.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(.orange)
                }
            }

            if transactionDayGroups.isEmpty {
                Section("Aktivnost") {
                    Text("Ni nakupov ali prodaj.")
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(Array(transactionDayGroups.enumerated()), id: \.element.id) { index, group in
                    Section {
                        ForEach(group.transactions) { transaction in
                            transactionRow(transaction)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        transactionToDelete = transaction
                                    } label: {
                                        Label("Izbriši", systemImage: "trash")
                                    }

                                    Button {
                                        editingTransaction = transaction
                                    } label: {
                                        Label("Uredi", systemImage: "pencil")
                                    }
                                }
                        }
                    } header: {
                        HStack {
                            if index == 0 {
                                Text("Aktivnost")
                            }
                            Spacer()
                            Text(group.date.formatted(date: .abbreviated, time: .omitted))
                        }
                    }
                }
            }
        }
        .navigationTitle(holding.symbol.isEmpty ? holding.name : holding.symbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showHoldingEditor = true
                    } label: {
                        Label("Uredi investicijo", systemImage: "pencil")
                    }

                    if holding.isArchived {
                        Button {
                            setArchived(false)
                        } label: {
                            Label("Aktiviraj", systemImage: "arrow.uturn.backward")
                        }
                    } else if (summary?.quantity ?? 0) == 0 {
                        Button {
                            setArchived(true)
                        } label: {
                            Label("Arhiviraj zaprto pozicijo", systemImage: "archivebox")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Več možnosti")
            }
        }
        .sheet(isPresented: $showBuy) {
            InvestmentTransactionEditorView(holding: holding, initialType: .buy)
        }
        .sheet(isPresented: $showSell) {
            InvestmentTransactionEditorView(holding: holding, initialType: .sell)
        }
        .sheet(isPresented: $showPriceEditor) {
            HoldingPriceEditorView(holding: holding)
        }
        .sheet(isPresented: $showHoldingEditor) {
            HoldingEditorView(holding: holding)
        }
        .sheet(item: $editingTransaction) { transaction in
            InvestmentTransactionEditorView(
                holding: holding,
                transaction: transaction
            )
        }
        .confirmationDialog(
            "Izbriši investicijsko transakcijo?",
            isPresented: Binding(
                get: { transactionToDelete != nil },
                set: { if !$0 { transactionToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) {
                deletePendingTransaction()
            }
            Button("Prekliči", role: .cancel) {
                transactionToDelete = nil
            }
        } message: {
            Text("Količina, vložena vrednost in donos se bodo ponovno izračunali. Če je bil vnos povezan z brokerskim cash računom, se bo spremenilo tudi njegovo stanje.")
        }
        .alert(
            "Spremembe ni mogoče shraniti",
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

    private var positionHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: holding.type.systemImage)
                    .font(.title3)
                    .foregroundStyle(.indigo)
                    .frame(width: 42, height: 42)
                    .background(.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(holding.name)
                        .font(.headline)
                    Text(positionSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            if let summary {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Trenutna vrednost")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(protectedMoney(summary.marketValue))
                            .font(.title2.bold())
                            .monospacedDigit()
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        Text("Donos")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(protectedSignedMoney(summary.totalProfitLoss))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(amountsHidden ? Color.secondary : profitLossColor(summary.totalProfitLoss))
                            .monospacedDigit()
                        if !amountsHidden, let percentage = positionAnalytics?.returnPercentage {
                            Text(signedPercentage(percentage))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(profitLossColor(summary.totalProfitLoss))
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }

    private var positionSubtitle: String {
        var parts: [String] = [holding.type.title]
        if !holding.symbol.isEmpty { parts.append(holding.symbol) }
        if !holding.isIncludedInNetWorth { parts.append("ni v neto premoženju") }
        if holding.isArchived { parts.append("arhivirano") }
        return parts.joined(separator: " · ")
    }

    private var priceUpdatedText: String {
        guard !amountsHidden else { return "******" }
        let date = holding.priceUpdatedAt.formatted(date: .abbreviated, time: .omitted)
        guard let days = positionAnalytics?.priceAgeDays, days > 0 else { return date }
        return "\(date) · pred \(days) d"
    }

    private func transactionRow(_ transaction: InvestmentTransaction) -> some View {
        HStack(spacing: 12) {
            Image(systemName: transaction.type.systemImage)
                .foregroundStyle(transaction.type == .buy ? Color.green : Color.orange)
                .frame(width: 34, height: 34)
                .background(
                    (transaction.type == .buy ? Color.green : Color.orange).opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.type.title)
                    .font(.body.weight(.medium))
                Text(transactionSubtitle(transaction))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Text(protectedMoney(transaction.cashAmount))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .onTapGesture {
            editingTransaction = transaction
        }
    }

    private func compactMetric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func metricRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .monospacedDigit()
        }
    }

    private func profitLossRow(_ title: String, value: Decimal) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(protectedSignedMoney(value))
                .fontWeight(.semibold)
                .foregroundStyle(amountsHidden ? Color.secondary : profitLossColor(value))
                .monospacedDigit()
        }
    }

    private func deletePendingTransaction() {
        guard let transactionToDelete else { return }
        let remaining = positionTransactions.filter { $0.id != transactionToDelete.id }

        guard InvestmentCalculator.validatesHistory(transactions: remaining) else {
            self.transactionToDelete = nil
            persistenceErrorMessage = "Te transakcije ni mogoče izbrisati, ker bi kasnejša prodaja presegla razpoložljivo količino."
            return
        }

        modelContext.delete(transactionToDelete)
        holding.updatedAt = .now
        self.transactionToDelete = nil
        saveContext(errorPrefix: "Brisanje transakcije ni uspelo")
    }

    private func setArchived(_ archived: Bool) {
        if archived, (summary?.quantity ?? 0) != 0 {
            persistenceErrorMessage = "Odprte pozicije ni mogoče arhivirati. Najprej prodaj preostalo količino."
            return
        }

        holding.isArchived = archived
        holding.updatedAt = .now
        saveContext(errorPrefix: archived ? "Arhiviranje ni uspelo" : "Aktiviranje ni uspelo")
        if archived { dismiss() }
    }

    private func saveContext(errorPrefix: String) {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "\(errorPrefix): \(error.localizedDescription)"
        }
    }

    private func protectedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: holding.currencyCode)
    }

    private func protectedSignedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.signedString(value, currencyCode: holding.currencyCode)
    }

    private func protectedQuantity(_ value: Decimal) -> String {
        amountsHidden ? "******" : quantityString(value)
    }

    private func protectedPercentage(_ value: Double) -> String {
        amountsHidden ? "******" : value.formatted(.number.precision(.fractionLength(1))) + " %"
    }

    private func transactionSubtitle(_ transaction: InvestmentTransaction) -> String {
        guard !amountsHidden else { return "******" }
        var parts = ["\(quantityString(transaction.quantity)) enot"]
        if transaction.fee > 0 {
            parts.append("provizija \(MoneyFormatter.string(transaction.fee, currencyCode: holding.currencyCode))")
        }
        return parts.joined(separator: " · ")
    }

    private func quantityString(_ value: Decimal) -> String {
        value.formatted(.number.precision(.fractionLength(0...8)))
    }

    private func signedPercentage(_ value: Double) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + value.formatted(.number.precision(.fractionLength(1))) + " %"
    }

    private func profitLossColor(_ value: Decimal) -> Color {
        if value > 0 { return .green }
        if value < 0 { return .red }
        return .secondary
    }
}
