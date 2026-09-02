import Charts
import SwiftData
import SwiftUI

struct HoldingPriceHistoryView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: \HoldingPriceSnapshot.date, order: .reverse)
    private var allSnapshots: [HoldingPriceSnapshot]
    @Query(sort: \InvestmentTransaction.date, order: .reverse)
    private var investmentTransactions: [InvestmentTransaction]

    let holding: Holding

    @State private var showAddPrice = false
    @State private var editingSnapshot: HoldingPriceSnapshot?
    @State private var snapshotToDelete: HoldingPriceSnapshot?
    @State private var errorMessage: String?

    private var snapshots: [HoldingPriceSnapshot] {
        HoldingPriceHistoryService.snapshots(for: holding, from: allSnapshots)
    }

    private var chartSnapshots: [HoldingPriceSnapshot] {
        snapshots.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    private var earliestPrice: HoldingPriceSnapshot? {
        chartSnapshots.first
    }

    private var latestPrice: HoldingPriceSnapshot? {
        chartSnapshots.last
    }

    private var priceChangePercentage: Double? {
        guard let first = earliestPrice?.price,
              let last = latestPrice?.price,
              first > 0 else { return nil }
        return ((last - first) / first * 100).doubleValue
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Trenutna cena")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(protectedMoney(holding.currentPrice))
                                .font(.title2.bold())
                                .monospacedDigit()
                        }

                        Spacer()

                        if let priceChangePercentage {
                            VStack(alignment: .trailing, spacing: 3) {
                                Text("Od prve cenitve")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(protectedSignedPercentage(priceChangePercentage))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(
                                        amountsHidden
                                            ? Color.secondary
                                            : (priceChangePercentage >= 0 ? Color.green : Color.red)
                                    )
                                    .monospacedDigit()
                            }
                        }
                    }

                    if amountsHidden {
                        privacyChartPlaceholder
                    } else if chartSnapshots.count > 1 {
                        Chart(chartSnapshots) { item in
                            AreaMark(
                                x: .value("Datum", item.date),
                                y: .value("Cena", item.price.doubleValue)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.indigo.opacity(0.20), Color.indigo.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Datum", item.date),
                                y: .value("Cena", item.price.doubleValue)
                            )
                            .foregroundStyle(.indigo)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                            PointMark(
                                x: .value("Datum", item.date),
                                y: .value("Cena", item.price.doubleValue)
                            )
                            .foregroundStyle(.indigo)
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 5))
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .frame(height: 210)
                    } else {
                        Text("Dodaj vsaj še eno zgodovinsko ceno za graf gibanja.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 130, alignment: .center)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                Button {
                    showAddPrice = true
                } label: {
                    Label("Dodaj zgodovinsko ceno", systemImage: "plus.circle")
                }
            }

            if snapshots.isEmpty {
                Section("Cenitve") {
                    Text("Ni shranjenih cenitev. Aplikacija bo ob naslednjem zagonu ustvarila začetno cenitev iz trenutne cene pozicije.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    ForEach(snapshots) { snapshot in
                        priceRow(snapshot)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                editingSnapshot = snapshot
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    snapshotToDelete = snapshot
                                } label: {
                                    Label("Izbriši", systemImage: "trash")
                                }

                                Button {
                                    editingSnapshot = snapshot
                                } label: {
                                    Label("Uredi", systemImage: "pencil")
                                }
                            }
                    }
                } header: {
                    Text("Cenitve")
                } footer: {
                    Text("Zgodovinski graf portfelja uporablja zadnjo znano opazovano ceno. Ročna cenitev ima prednost isti dan, novejši dejanski nakup ali prodaja pa lahko služi kot transparenten fallback do naslednje cenitve.")
                }
            }
        }
        .navigationTitle(holding.symbol.isEmpty ? "Zgodovina cene" : holding.symbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddPrice = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj ceno")
            }
        }
        .sheet(isPresented: $showAddPrice) {
            HoldingPriceEditorView(holding: holding)
        }
        .sheet(item: $editingSnapshot) { snapshot in
            HoldingPriceEditorView(holding: holding, snapshot: snapshot)
        }
        .confirmationDialog(
            "Izbrišem to cenitev?",
            isPresented: Binding(
                get: { snapshotToDelete != nil },
                set: { if !$0 { snapshotToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) {
                if let snapshotToDelete {
                    delete(snapshotToDelete)
                }
            }
            Button("Prekliči", role: .cancel) { snapshotToDelete = nil }
        } message: {
            Text("Zgodovinski graf se bo po izbrisu ponovno izračunal.")
        }
        .alert(
            "Cenitve ni mogoče spremeniti",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("V redu", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var privacyChartPlaceholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "eye.slash")
                .font(.title3)
            Text("Graf cene je skrit")
                .font(.subheadline.weight(.semibold))
            Text("Prikaži zneske, da se prikaže tudi oblika gibanja cene.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private func priceRow(_ snapshot: HoldingPriceSnapshot) -> some View {
        HStack(spacing: 12) {
            Image(systemName: snapshot.source.systemImage)
                .foregroundStyle(.indigo)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.subheadline.weight(.semibold))
                Text(snapshot.source.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(protectedMoney(snapshot.price))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 2)
    }

    private func delete(_ snapshot: HoldingPriceSnapshot) {
        do {
            try HoldingPriceHistoryService.delete(snapshot, context: modelContext)
            try modelContext.save()
            snapshotToDelete = nil
        } catch {
            modelContext.rollback()
            snapshotToDelete = nil
            errorMessage = error.localizedDescription
        }
    }

    private func protectedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: holding.currencyCode)
    }

    private func protectedSignedPercentage(_ value: Double) -> String {
        guard !amountsHidden else { return "******" }
        let prefix = value > 0 ? "+" : ""
        return prefix + value.formatted(.number.precision(.fractionLength(1))) + " %"
    }
}
