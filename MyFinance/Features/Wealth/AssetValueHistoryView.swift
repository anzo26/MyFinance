import Charts
import SwiftData
import SwiftUI

struct AssetValueHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    let asset: Asset

    @Query(sort: \AssetValueSnapshot.date, order: .reverse)
    private var allSnapshots: [AssetValueSnapshot]

    @State private var showNewSnapshot = false
    @State private var editingSnapshot: AssetValueSnapshot?
    @State private var snapshotToDelete: AssetValueSnapshot?
    @State private var errorMessage: String?

    private var snapshots: [AssetValueSnapshot] {
        ManualWealthHistoryService.assetSnapshots(for: asset, from: allSnapshots)
    }

    private var chartSnapshots: [AssetValueSnapshot] {
        snapshots.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.updatedAt < rhs.updatedAt
        }
    }

    private var currentValue: Decimal {
        snapshots.first(where: { $0.source != .archived })?.value ?? asset.currentValue
    }

    private var firstValue: Decimal? {
        chartSnapshots.first(where: { $0.source != .archived })?.value
    }

    private var change: Decimal? {
        guard let firstValue else { return nil }
        return currentValue - firstValue
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Trenutna vrednost")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(protectedMoney(currentValue))
                                .font(.title2.bold())
                                .monospacedDigit()
                        }
                        Spacer()
                        if let change {
                            Text(amountsHidden ? "******" : MoneyFormatter.signedString(change, currencyCode: asset.currencyCode))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(amountsHidden ? Color.secondary : (change >= 0 ? Color.green : Color.red))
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
                                y: .value("Vrednost", snapshot.value.doubleValue)
                            )
                            .foregroundStyle(.teal)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                            PointMark(
                                x: .value("Datum", snapshot.date),
                                y: .value("Vrednost", snapshot.value.doubleValue)
                            )
                            .foregroundStyle(.teal)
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
                        description: Text("Dodaj prvo datirano cenitev.")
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
                Text("Med dvema cenitvama My Finance uporablja zadnjo znano vrednost. Sistemski dogodki arhiviranja ostanejo nespremenljivi zaradi pravilne zgodovinske sledi.")
            }
        }
        .navigationTitle("Zgodovina vrednosti")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewSnapshot = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj cenitev")
            }
        }
        .sheet(isPresented: $showNewSnapshot) {
            AssetValueSnapshotEditorView(asset: asset)
        }
        .sheet(item: $editingSnapshot) { snapshot in
            AssetValueSnapshotEditorView(asset: asset, snapshot: snapshot)
        }
        .confirmationDialog(
            "Izbriši cenitev?",
            isPresented: Binding(
                get: { snapshotToDelete != nil },
                set: { if !$0 { snapshotToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) { deleteSelectedSnapshot() }
            Button("Prekliči", role: .cancel) { snapshotToDelete = nil }
        } message: {
            Text("Zgodovinski graf se bo ponovno izračunal iz preostalih cenitev.")
        }
        .alert("Cenitve ni mogoče izbrisati", isPresented: Binding(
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
            Text("Graf vrednosti je skrit")
                .font(.subheadline.weight(.semibold))
            Text("Prikaži zneske, da se prikaže tudi oblika zgodovinskega gibanja.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private func snapshotRow(_ snapshot: AssetValueSnapshot) -> some View {
        HStack(spacing: 12) {
            Image(systemName: snapshot.source.systemImage)
                .foregroundStyle(snapshot.source == .archived ? Color.orange : Color.teal)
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

            Text(protectedMoney(snapshot.value))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.vertical, 3)
    }

    private func protectedMoney(_ value: Decimal) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: asset.currencyCode)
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
