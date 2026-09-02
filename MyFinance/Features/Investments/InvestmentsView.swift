import Foundation
import SwiftData
import SwiftUI

struct InvestmentsView: View {
    private enum PositionFilter: String, CaseIterable, Identifiable {
        case open
        case closed
        case archived

        var id: String { rawValue }

        var title: String {
            switch self {
            case .open: return "Odprte"
            case .closed: return "Zaprte"
            case .archived: return "Arhiv."
            }
        }
    }

    private enum PositionSort: String, CaseIterable, Identifiable {
        case marketValue
        case returnPercentage
        case profitLoss
        case name

        var id: String { rawValue }

        var title: String {
            switch self {
            case .marketValue: return "Vrednost"
            case .returnPercentage: return "Donos"
            case .profitLoss: return "P&L"
            case .name: return "Ime"
            }
        }

        var systemImage: String {
            switch self {
            case .marketValue: return "eurosign.circle"
            case .returnPercentage: return "percent"
            case .profitLoss: return "arrow.up.arrow.down"
            case .name: return "textformat"
            }
        }
    }

    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var holdings: [Holding]
    @Query(sort: \InvestmentTransaction.date, order: .reverse)
    private var investmentTransactions: [InvestmentTransaction]
    @Query private var priceSnapshots: [HoldingPriceSnapshot]

    @State private var showNewHolding = false
    @State private var holdingToDelete: Holding?
    @State private var persistenceErrorMessage: String?
    @State private var selectedFilter: PositionFilter = .open
    @State private var selectedSort: PositionSort = .marketValue
    @State private var searchText = ""

    private var analytics: InvestmentAnalyticsSnapshot? {
        try? InvestmentAnalytics.snapshot(
            holdings: holdings,
            transactions: investmentTransactions
        )
    }

    private func visibleHoldings(using snapshot: InvestmentAnalyticsSnapshot?) -> [Holding] {
        let filtered = holdings.filter { holding in
            guard let item = snapshot?.position(id: holding.id) else { return false }

            let matchesStatus: Bool
            switch selectedFilter {
            case .open: matchesStatus = item.status == .open
            case .closed: matchesStatus = item.status == .closed
            case .archived: matchesStatus = item.status == .archived
            }

            guard matchesStatus else { return false }
            guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return true }

            let query = searchText.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            let searchableText = [
                holding.name,
                holding.symbol,
                holding.type.title,
                holding.account?.name ?? ""
            ]
            .joined(separator: " ")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)

            return searchableText.contains(query)
        }

        return filtered.sorted { positionSort($0, $1, snapshot: snapshot) }
    }

    var body: some View {
        let snapshot = analytics
        let visible = visibleHoldings(using: snapshot)

        return List {
            Section {
                portfolioHeader(snapshot)
            }

            Section {
                Picker("Prikaz", selection: $selectedFilter) {
                    ForEach(PositionFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Filter pozicij")
            }

            Section {
                if visible.isEmpty {
                    emptyState
                } else {
                    ForEach(visible) { holding in
                        positionNavigationRow(holding, snapshot: snapshot)
                    }
                }
            } header: {
                HStack {
                    Text(sectionTitle)
                    Spacer()
                    if !visible.isEmpty {
                        Text("\(visible.count)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Label("Cene se vnašajo ročno in so vedno v osnovni valuti aplikacije. Analitika temelji na zadnjih vnesenih cenah in zgodovini nakupov/prodaj.", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Investicije")
        .searchable(text: $searchText, prompt: "Ime, simbol, vrsta ali račun")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Menu {
                    Picker("Razvrsti po", selection: $selectedSort) {
                        ForEach(PositionSort.allCases) { sort in
                            Label(sort.title, systemImage: sort.systemImage)
                                .tag(sort)
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down.circle")
                }
                .accessibilityLabel("Razvrsti pozicije")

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
            Text("Pozicija, njena zgodovina nakupov/prodaj in vse shranjene cenitve bodo trajno izbrisane. Tega koraka ni mogoče razveljaviti.")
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

    private func portfolioHeader(_ snapshot: InvestmentAnalyticsSnapshot?) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Vrednost portfelja")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(protectedMoney(snapshot?.marketValue ?? 0))
                        .font(.title2.bold())
                        .monospacedDigit()
                }

                Spacer()

                if let analytics = snapshot {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("Skupni P&L")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(protectedSignedMoney(analytics.totalProfitLoss))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(amountsHidden ? Color.secondary : profitLossColor(analytics.totalProfitLoss))
                            .monospacedDigit()
                        if !amountsHidden, let percentage = analytics.totalReturnPercentage {
                            Text(signedPercentage(percentage))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(profitLossColor(analytics.totalProfitLoss))
                                .monospacedDigit()
                        }
                    }
                }
            }

            Divider()

            HStack(spacing: 18) {
                compactMetric("Vloženi kapital", value: protectedMoney(snapshot?.remainingCostBasis ?? 0))
                compactMetric("Odprte pozicije", value: "\(snapshot?.openPositionCount ?? 0)")
            }

            NavigationLink {
                PortfolioAnalyticsView()
            } label: {
                Label("Odpri analitiko portfelja", systemImage: "chart.pie.fill")
                    .font(.subheadline.weight(.semibold))
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var emptyState: some View {
        if holdings.isEmpty {
            emptyRow(
                systemImage: "chart.line.uptrend.xyaxis",
                title: "Portfelj je prazen",
                message: "Dodaj prvo investicijo in izberi, ali že obstaja ali gre za nov nakup."
            )
        } else if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            emptyRow(
                systemImage: "magnifyingglass",
                title: "Ni zadetkov",
                message: "Poskusi drugo ime, simbol, vrsto investicije ali račun."
            )
        } else {
            switch selectedFilter {
            case .open:
                emptyRow(
                    systemImage: "chart.line.uptrend.xyaxis",
                    title: "Ni odprtih pozicij",
                    message: "Zaprte in arhivirane pozicije lahko odpreš z zgornjim filtrom."
                )
            case .closed:
                emptyRow(
                    systemImage: "checkmark.circle",
                    title: "Ni zaprtih pozicij",
                    message: "Pozicija je zaprta, ko je njena izračunana količina enaka 0."
                )
            case .archived:
                emptyRow(
                    systemImage: "archivebox",
                    title: "Ni arhiviranih pozicij",
                    message: "Zaprto pozicijo lahko arhiviraš iz njenega menija."
                )
            }
        }
    }

    private var sectionTitle: String {
        switch selectedFilter {
        case .open: return "Odprte pozicije"
        case .closed: return "Zaprte pozicije"
        case .archived: return "Arhivirane pozicije"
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

    private func positionNavigationRow(
        _ holding: Holding,
        snapshot: InvestmentAnalyticsSnapshot?
    ) -> some View {
        NavigationLink {
            HoldingDetailView(holding: holding)
        } label: {
            positionRow(holding, snapshot: snapshot)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            let quantity = snapshot?.position(id: holding.id)?.quantity ?? 0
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

    private func positionRow(
        _ holding: Holding,
        snapshot: InvestmentAnalyticsSnapshot?
    ) -> some View {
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
                Text(positionSubtitle(holding, snapshot: snapshot))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            if let item = snapshot?.position(id: holding.id) {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(protectedMoney(item.marketValue))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .monospacedDigit()

                    if amountsHidden {
                        Text("******")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        HStack(spacing: 4) {
                            Text(MoneyFormatter.signedString(item.totalProfitLoss, currencyCode: holding.currencyCode))
                            if let percentage = item.returnPercentage {
                                Text("· \(signedPercentage(percentage))")
                            }
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(profitLossColor(item.totalProfitLoss))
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

    private func positionSubtitle(
        _ holding: Holding,
        snapshot: InvestmentAnalyticsSnapshot?
    ) -> String {
        var parts: [String] = [holding.name]
        if let item = snapshot?.position(id: holding.id), !amountsHidden {
            if item.status == .open {
                parts.append("\(quantityString(item.quantity)) enot")
            }
            if item.isPriceStale {
                parts.append("cena \(item.priceAgeDays) dni")
            }
        }
        if let accountName = holding.account?.name { parts.append(accountName) }
        if !holding.isIncludedInNetWorth { parts.append("ni v neto premoženju") }
        return parts.joined(separator: " · ")
    }

    private func positionSort(
        _ lhs: Holding,
        _ rhs: Holding,
        snapshot: InvestmentAnalyticsSnapshot?
    ) -> Bool {
        let left = snapshot?.position(id: lhs.id)
        let right = snapshot?.position(id: rhs.id)

        switch selectedSort {
        case .marketValue:
            if left?.marketValue != right?.marketValue {
                return (left?.marketValue ?? 0) > (right?.marketValue ?? 0)
            }
        case .returnPercentage:
            if left?.returnPercentage != right?.returnPercentage {
                return (left?.returnPercentage ?? -.infinity) > (right?.returnPercentage ?? -.infinity)
            }
        case .profitLoss:
            if left?.totalProfitLoss != right?.totalProfitLoss {
                return (left?.totalProfitLoss ?? 0) > (right?.totalProfitLoss ?? 0)
            }
        case .name:
            return displayName(lhs).localizedStandardCompare(displayName(rhs)) == .orderedAscending
        }

        return displayName(lhs).localizedStandardCompare(displayName(rhs)) == .orderedAscending
    }

    private func displayName(_ holding: Holding) -> String {
        holding.symbol.isEmpty ? holding.name : holding.symbol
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
        let quantity = analytics?.position(id: holding.id)?.quantity ?? 0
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
        for snapshot in priceSnapshots where snapshot.holding?.id == holdingToDelete.id {
            modelContext.delete(snapshot)
        }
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

    private func protectedSignedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.signedString(value, currencyCode: baseCurrency)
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
