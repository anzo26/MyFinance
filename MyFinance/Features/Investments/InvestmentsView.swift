import Foundation
import SwiftData
import SwiftUI

struct InvestmentsView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var holdings: [Holding]
    @Query(sort: \InvestmentTransaction.date, order: .reverse)
    private var investmentTransactions: [InvestmentTransaction]

    @State private var showNewHolding = false
    @State private var holdingToDelete: Holding?
    @State private var persistenceErrorMessage: String?

    private var activeHoldings: [Holding] {
        holdings.filter { !$0.isArchived }
    }

    private var archivedHoldings: [Holding] {
        holdings.filter(\.isArchived)
    }

    private var openHoldings: [Holding] {
        activeHoldings.filter { positionSummary(for: $0)?.quantity ?? 0 > 0 }
    }

    private var closedHoldings: [Holding] {
        activeHoldings.filter { positionSummary(for: $0)?.quantity == 0 }
    }

    private var portfolioSummary: InvestmentPortfolioSummary? {
        try? InvestmentCalculator.portfolioSummary(
            holdings: holdings,
            transactions: investmentTransactions,
            includeArchived: true
        )
    }

    var body: some View {
        List {
            Section {
                portfolioHeader
            }

            Section {
                if openHoldings.isEmpty {
                    emptyRow(
                        systemImage: "chart.line.uptrend.xyaxis",
                        title: "Ni odprtih pozicij",
                        message: holdings.isEmpty
                            ? "Dodaj prvo investicijo in začetni nakup."
                            : "Vse aktivne pozicije so trenutno zaprte."
                    )
                } else {
                    ForEach(openHoldings) { holding in
                        positionNavigationRow(holding)
                    }
                }
            } header: {
                Text("Odprte pozicije")
            }

            if !closedHoldings.isEmpty {
                Section("Zaprte pozicije") {
                    ForEach(closedHoldings) { holding in
                        positionNavigationRow(holding)
                    }
                }
            }

            if !archivedHoldings.isEmpty {
                Section("Arhivirano") {
                    ForEach(archivedHoldings) { holding in
                        positionNavigationRow(holding)
                            .opacity(0.68)
                    }
                }
            }

            Section {
                Label("Cene se vnašajo ročno in so vedno v osnovni valuti aplikacije. My Finance v tej fazi ne pridobiva tržnih podatkov in ne uporablja menjalnih tečajev.", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Investicije")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewHolding = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj investicijo")
            }
        }
        .sheet(isPresented: $showNewHolding) {
            HoldingEditorView()
        }
        .confirmationDialog(
            "Izbriši investicijo?",
            isPresented: Binding(
                get: { holdingToDelete != nil },
                set: { if !$0 { holdingToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) {
                deletePendingHolding()
            }
            Button("Prekliči", role: .cancel) {
                holdingToDelete = nil
            }
        } message: {
            Text("Pozicija in celotna zgodovina njenih nakupov ter prodaj bodo trajno izbrisani. Tega koraka ni mogoče razveljaviti.")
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

    private var portfolioHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Vrednost portfelja")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(protectedMoney(portfolioSummary?.marketValue ?? 0))
                        .font(.title2.bold())
                        .monospacedDigit()
                }

                Spacer()

                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.title2)
                    .foregroundStyle(.indigo)
            }

            Divider()

            portfolioLine("Vloženi kapital", value: portfolioSummary?.remainingCostBasis ?? 0)
            profitLossLine(
                "Nerealizirano",
                value: portfolioSummary?.unrealizedProfitLoss ?? 0,
                percentage: portfolioSummary?.unrealizedReturnPercentage
            )
            profitLossLine("Realizirano", value: portfolioSummary?.realizedProfitLoss ?? 0)
        }
        .padding(.vertical, 6)
    }

    private func positionNavigationRow(_ holding: Holding) -> some View {
        NavigationLink {
            HoldingDetailView(holding: holding)
        } label: {
            positionRow(holding)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            let quantity = positionSummary(for: holding)?.quantity ?? 0
            if holding.isArchived {
                Button {
                    setArchived(false, holding: holding)
                } label: {
                    Label("Aktiviraj", systemImage: "arrow.uturn.backward")
                }
                .tint(.green)
            } else if quantity == 0 {
                Button {
                    setArchived(true, holding: holding)
                } label: {
                    Label("Arhiviraj", systemImage: "archivebox")
                }
                .tint(.orange)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                holdingToDelete = holding
            } label: {
                Label("Izbriši", systemImage: "trash")
            }
        }
    }

    private func positionRow(_ holding: Holding) -> some View {
        HStack(spacing: 12) {
            Image(systemName: holding.type.systemImage)
                .font(.headline)
                .foregroundStyle(.indigo)
                .frame(width: 38, height: 38)
                .background(.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(holding.symbol.isEmpty ? holding.name : holding.symbol)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Text(positionSubtitle(holding))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            if let summary = positionSummary(for: holding) {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(protectedMoney(summary.marketValue))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                    if amountsHidden {
                        Text("******")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(MoneyFormatter.signedString(summary.unrealizedProfitLoss, currencyCode: holding.currencyCode))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(profitLossColor(summary.unrealizedProfitLoss))
                            .monospacedDigit()
                    }
                }
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 3)
    }

    private func positionSubtitle(_ holding: Holding) -> String {
        var parts: [String] = [holding.name]
        if !amountsHidden, let summary = positionSummary(for: holding) {
            parts.append("\(quantityString(summary.quantity)) enot")
        }
        if let accountName = holding.account?.name { parts.append(accountName) }
        if !holding.isIncludedInNetWorth { parts.append("ni v neto premoženju") }
        return parts.joined(separator: " · ")
    }

    private func positionSummary(for holding: Holding) -> InvestmentPositionSummary? {
        try? InvestmentCalculator.positionSummary(
            for: holding,
            transactions: investmentTransactions
        )
    }

    private func portfolioLine(_ title: String, value: Decimal) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(protectedMoney(value))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }

    private func profitLossLine(_ title: String, value: Decimal, percentage: Double? = nil) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            if amountsHidden {
                Text("******")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            } else {
                HStack(spacing: 5) {
                    Text(MoneyFormatter.signedString(value, currencyCode: baseCurrency))
                    if let percentage {
                        Text("(\(signedPercentage(percentage)))")
                            .font(.caption)
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(profitLossColor(value))
                .monospacedDigit()
            }
        }
    }

    private func emptyRow(systemImage: String, title: String, message: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .frame(width: 30)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 5)
    }

    private func setArchived(_ archived: Bool, holding: Holding) {
        let quantity = positionSummary(for: holding)?.quantity ?? 0
        if archived, quantity != 0 {
            persistenceErrorMessage = "Odprte pozicije ni mogoče arhivirati. Najprej prodaj preostalo količino."
            return
        }

        holding.isArchived = archived
        holding.updatedAt = .now
        saveContext(errorPrefix: archived ? "Arhiviranje ni uspelo" : "Aktiviranje ni uspelo")
    }

    private func deletePendingHolding() {
        guard let holdingToDelete else { return }

        // Holding owns its investment history through a cascade relationship.
        modelContext.delete(holdingToDelete)
        self.holdingToDelete = nil
        saveContext(errorPrefix: "Brisanje investicije ni uspelo")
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
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: baseCurrency)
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
