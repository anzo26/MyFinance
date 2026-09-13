import Charts
import SwiftData
import SwiftUI

struct HoldingPriceHistoryView: View {
    private struct ValuePoint: Identifiable {
        let snapshot: HoldingPriceSnapshot
        let quantity: Decimal
        let marketValue: Decimal

        var id: UUID { snapshot.id }
        var date: Date { snapshot.date }
    }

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

    private var valuePoints: [ValuePoint] {
        chartSnapshots.compactMap { snapshot in
            let quantity = quantity(on: snapshot.date)
            guard quantity > 0 else { return nil }
            return ValuePoint(
                snapshot: snapshot,
                quantity: quantity,
                marketValue: quantity * snapshot.price
            )
        }
    }

    private var currentSummary: InvestmentPositionSummary? {
        try? InvestmentCalculator.positionSummary(
            for: holding,
            transactions: investmentTransactions
        )
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Trenutna vrednost")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(protectedMoney(currentSummary?.marketValue ?? 0))
                                .font(.title2.bold())
                                .monospacedDigit()
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 3) {
                            Text("Vrednotenja")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(snapshots.count)")
                                .font(.subheadline.weight(.semibold))
                        }
                    }

                    if amountsHidden {
                        privacyChartPlaceholder
                    } else if valuePoints.count > 1 {
                        Chart(valuePoints) { item in
                            AreaMark(
                                x: .value("Datum", item.date),
                                y: .value("Vrednost", item.marketValue.doubleValue)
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
                                y: .value("Vrednost", item.marketValue.doubleValue)
                            )
                            .foregroundStyle(.indigo)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                            PointMark(
                                x: .value("Datum", item.date),
                                y: .value("Vrednost", item.marketValue.doubleValue)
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
                        Text("Dodaj vsaj še eno vrednotenje za graf gibanja pozicije.")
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
                    Label("Dodaj vrednotenje", systemImage: "plus.circle")
                }
            }

            if snapshots.isEmpty {
                Section("Vrednotenja") {
                    Text("Ni shranjenih vrednotenj. Aplikacija bo ob naslednjem zagonu ustvarila začetno vrednotenje iz trenutne cene pozicije.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    ForEach(snapshots) { snapshot in
                        valueRow(snapshot)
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
                    Text("Vrednotenja")
                } footer: {
                    Text("My Finance interno shrani ceno na enoto, vmesnik pa prikazuje skupno vrednost pozicije glede na količino na izbrani dan. Nakupi in prodaje zato vplivajo tudi na obliko tega grafa.")
                }
            }
        }
        .navigationTitle(holding.symbol.isEmpty ? "Zgodovina vrednosti" : holding.symbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddPrice = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj vrednotenje")
            }
        }
        .sheet(isPresented: $showAddPrice) {
            HoldingPriceEditorView(holding: holding)
        }
        .sheet(item: $editingSnapshot) { snapshot in
            HoldingPriceEditorView(holding: holding, snapshot: snapshot)
        }
        .confirmationDialog(
            "Izbrišem to vrednotenje?",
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
            "Vrednotenja ni mogoče spremeniti",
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
            Text("Graf vrednosti je skrit")
                .font(.subheadline.weight(.semibold))
            Text("Prikaži zneske, da se prikaže tudi oblika gibanja vrednosti.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private func valueRow(_ snapshot: HoldingPriceSnapshot) -> some View {
        let quantity = quantity(on: snapshot.date)
        let marketValue = quantity * snapshot.price

        return HStack(spacing: 12) {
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

            VStack(alignment: .trailing, spacing: 2) {
                Text(protectedMoney(marketValue))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()

                if !amountsHidden, quantity > 0 {
                    Text("\(quantityString(quantity)) × \(MoneyFormatter.string(snapshot.price, currencyCode: holding.currencyCode))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func quantity(on date: Date) -> Decimal {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? date
        let endOfDay = nextDay.addingTimeInterval(-1)

        return (try? InvestmentCalculator.positionSummary(
            for: holding,
            transactions: investmentTransactions,
            asOf: min(endOfDay, .now)
        ).quantity) ?? 0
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

    private func quantityString(_ value: Decimal) -> String {
        value.formatted(.number.precision(.fractionLength(0...8)))
    }
}
