import Charts
import SwiftData
import SwiftUI

struct LiabilityBalanceHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    let liability: Liability

    @Query(sort: \LiabilityBalanceSnapshot.date, order: .reverse)
    private var allSnapshots: [LiabilityBalanceSnapshot]

    @State private var showNewSnapshot = false
    @State private var editingSnapshot: LiabilityBalanceSnapshot?
    @State private var snapshotToDelete: LiabilityBalanceSnapshot?
    @State private var errorMessage: String?

    private var snapshots: [LiabilityBalanceSnapshot] {
        ManualWealthHistoryService.liabilitySnapshots(for: liability, from: allSnapshots)
    }

    private var chartSnapshots: [LiabilityBalanceSnapshot] {
        snapshots.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.updatedAt < rhs.updatedAt
        }
    }

    private var currentBalance: Decimal {
        snapshots.first(where: { $0.source != .archived })?.balance ?? liability.currentBalance
    }

    private var firstBalance: Decimal? {
        chartSnapshots.first(where: { $0.source != .archived })?.balance
    }

    private var reduction: Decimal? {
        guard let firstBalance else { return nil }
        return firstBalance - currentBalance
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Trenutni dolg")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(protectedMoney(currentBalance))
                                .font(.title2.bold())
                                .monospacedDigit()
                        }
                        Spacer()
                        if let reduction {
                            Text(amountsHidden ? "******" : MoneyFormatter.signedString(reduction, currencyCode: liability.currencyCode))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(amountsHidden ? Color.secondary : (reduction >= 0 ? Color.green : Color.red))
                                .monospacedDigit()
                        }
                    }

                    if chartSnapshots.count > 1 {
                        if amountsHidden {
                            privacyChartPlaceholder
                        } else {
                            Chart(chartSnapshots) { snapshot in
                            LineMark(
                                x: .value("Datum", snapshot.date),
                                y: .value("Dolg", snapshot.balance.doubleValue)
                            )
                            .foregroundStyle(.red)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                            PointMark(
                                x: .value("Datum", snapshot.date),
                                y: .value("Dolg", snapshot.balance.doubleValue)
                            )
                            .foregroundStyle(.red)
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { _ in
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel()
                            }
                        }
                            .frame(height: 190)
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            Section {
                if snapshots.isEmpty {
                    ContentUnavailableView(
                        "Ni zgodovine",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Dodaj prvo datirano stanje dolga.")
                    )
                } else {
                    ForEach(snapshots) { snapshot in
                        snapshotRow(snapshot)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if snapshot.source == .manual {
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
                    }
                }
            } header: {
                Text("Zgodovina")
            } footer: {
                Text("Med dvema stanjema My Finance uporablja zadnje znano stanje dolga. Sistemski dogodki arhiviranja ostanejo nespremenljivi zaradi pravilne zgodovinske sledi.")
            }
        }
        .navigationTitle("Zgodovina dolga")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewSnapshot = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj stanje dolga")
            }
        }
        .sheet(isPresented: $showNewSnapshot) {
            LiabilityBalanceSnapshotEditorView(liability: liability)
        }
        .sheet(item: $editingSnapshot) { snapshot in
            LiabilityBalanceSnapshotEditorView(liability: liability, snapshot: snapshot)
        }
        .confirmationDialog(
            "Izbriši stanje?",
            isPresented: Binding(
                get: { snapshotToDelete != nil },
                set: { if !$0 { snapshotToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) { deleteSelectedSnapshot() }
            Button("Prekliči", role: .cancel) { snapshotToDelete = nil }
        } message: {
            Text("Zgodovinski graf se bo ponovno izračunal iz preostalih stanj.")
        }
        .alert("Stanja ni mogoče izbrisati", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("V redu", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var privacyChartPlaceholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "eye.slash")
                .font(.title3)
            Text("Graf dolga je skrit")
                .font(.subheadline.weight(.semibold))
            Text("Prikaži zneske, da se prikaže tudi oblika zgodovinskega gibanja.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private func snapshotRow(_ snapshot: LiabilityBalanceSnapshot) -> some View {
        HStack(spacing: 12) {
            Image(systemName: snapshot.source.systemImage)
                .foregroundStyle(snapshot.source == .archived ? Color.orange : Color.red)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(snapshot.source.title)
                    .font(.subheadline.weight(.semibold))
                Text(snapshot.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !snapshot.note.isEmpty {
                    Text(snapshot.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 12)

            Text(protectedMoney(snapshot.balance))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 3)
    }

    private func protectedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: liability.currencyCode)
    }

    private func deleteSelectedSnapshot() {
        guard let snapshotToDelete else { return }
        do {
            try ManualWealthHistoryService.delete(snapshotToDelete, context: modelContext)
            try modelContext.save()
            self.snapshotToDelete = nil
        } catch {
            modelContext.rollback()
            self.snapshotToDelete = nil
            errorMessage = error.localizedDescription
        }
    }
}
