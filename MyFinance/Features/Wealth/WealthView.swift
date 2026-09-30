import Foundation
import SwiftData
import SwiftUI

struct WealthView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query private var accounts: [Account]
    @Query private var transactions: [FinanceTransaction]
    @Query(sort: [SortDescriptor(\Asset.sortOrder), SortDescriptor(\Asset.createdAt)])
    private var assets: [Asset]
    @Query(sort: [SortDescriptor(\Liability.sortOrder), SortDescriptor(\Liability.createdAt)])
    private var liabilities: [Liability]
    @Query(sort: [SortDescriptor(\Holding.sortOrder), SortDescriptor(\Holding.createdAt)])
    private var holdings: [Holding]
    @Query private var investmentTransactions: [InvestmentTransaction]
    @Query private var balanceSnapshots: [BalanceSnapshot]
    @Query private var assetValueSnapshots: [AssetValueSnapshot]
    @Query private var liabilityBalanceSnapshots: [LiabilityBalanceSnapshot]

    @State private var showNewAsset = false
    @State private var showNewLiability = false
    @State private var editingAsset: Asset?
    @State private var editingLiability: Liability?
    @State private var assetToDelete: Asset?
    @State private var liabilityToDelete: Liability?
    @State private var persistenceErrorMessage: String?

    private var activeInvestmentAccounts: [Account] {
        accounts.filter { !$0.isArchived && $0.type == .investments }
    }

    private var activeAssets: [Asset] { assets.filter { !$0.isArchived } }
    private var archivedAssets: [Asset] { assets.filter(\.isArchived) }
    private var activeLiabilities: [Liability] { liabilities.filter { !$0.isArchived } }
    private var archivedLiabilities: [Liability] { liabilities.filter(\.isArchived) }

    private var summary: WealthSummary {
        WealthCalculator.summary(
            accounts: accounts,
            transactions: transactions,
            assets: assets,
            liabilities: liabilities,
            holdings: holdings,
            investmentTransactions: investmentTransactions,
            balanceSnapshots: balanceSnapshots
        )
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Neto premoženje")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(protectedMoney(summary.netWorth))
                                .font(.title2.bold())
                                .monospacedDigit()
                        }

                        Spacer()

                        Image(systemName: "chart.pie.fill")
                            .font(.title2)
                            .foregroundStyle(.teal)
                    }

                    Divider()

                    wealthLine("Sredstva skupaj", value: summary.grossAssets, systemImage: "plus.circle.fill")
                    wealthLine("Obveznosti skupaj", value: summary.totalLiabilities, systemImage: "minus.circle.fill")
                    wealthLine("Stanja na računih", value: summary.accountNetValue, systemImage: "wallet.bifold")
                    wealthLine("Investicije", value: summary.investmentValue, systemImage: "chart.line.uptrend.xyaxis")
                    wealthLine("Ročno premoženje", value: summary.manualAssetValue, systemImage: "house.and.flag")
                    wealthLine("Ročne obveznosti", value: summary.manualLiabilityValue, systemImage: "creditcard")
                }
                .padding(.vertical, 6)
            }

            Section {
                if activeInvestmentAccounts.isEmpty {
                    emptyRow(
                        systemImage: "chart.line.uptrend.xyaxis",
                        title: "Ni investicijskega računa",
                        message: "V Računih dodaj račun vrste Investicije in vpisuj samo njegovo skupno trenutno vrednost."
                    )
                } else {
                    ForEach(activeInvestmentAccounts) { account in
                        NavigationLink {
                            AccountDetailView(account: account)
                        } label: {
                            HStack(spacing: 12) {
                                itemIcon(account.type.systemImage, tint: .indigo)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(account.name)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Text("Investicijski račun")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer(minLength: 12)

                                Text(protectedMoney(
                                    FinanceCalculator.balance(
                                        for: account,
                                        transactions: transactions,
                                        investmentTransactions: investmentTransactions,
                                        snapshots: balanceSnapshots
                                    ),
                                    currencyCode: account.currencyCode
                                ))
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            } header: {
                Text("Investicije")
            }

            Section {
                if activeAssets.isEmpty {
                    emptyRow(
                        systemImage: "house.and.flag",
                        title: "Ni ročno dodanega premoženja",
                        message: "Dodaj nepremičnino, vozilo, poslovni delež ali drugo premoženje."
                    )
                } else {
                    ForEach(activeAssets) { asset in
                        assetRow(asset)
                    }
                }
            } header: {
                Text("Premoženje")
            }

            Section {
                if activeLiabilities.isEmpty {
                    emptyRow(
                        systemImage: "creditcard.trianglebadge.exclamationmark",
                        title: "Ni ročno dodanih obveznosti",
                        message: "Dodaj kredit, kartico ali drugo obveznost, če jo želiš vključiti v neto premoženje."
                    )
                } else {
                    ForEach(activeLiabilities) { liability in
                        liabilityRow(liability)
                    }
                }
            } header: {
                Text("Obveznosti")
            }

            if !archivedAssets.isEmpty || !archivedLiabilities.isEmpty {
                Section("Arhivirano") {
                    ForEach(archivedAssets) { asset in
                        assetRow(asset)
                            .opacity(0.68)
                    }

                    ForEach(archivedLiabilities) { liability in
                        liabilityRow(liability)
                            .opacity(0.68)
                    }
                }
            }
        }
        .navigationTitle("Premoženje")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showNewAsset = true
                    } label: {
                        Label("Dodaj premoženje", systemImage: "plus.circle")
                    }

                    Button {
                        showNewLiability = true
                    } label: {
                        Label("Dodaj obveznost", systemImage: "minus.circle")
                    }
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj premoženje ali obveznost")
            }
        }
        .sheet(isPresented: $showNewAsset) {
            AssetEditorView()
        }
        .sheet(isPresented: $showNewLiability) {
            LiabilityEditorView()
        }
        .sheet(item: $editingAsset) { asset in
            AssetEditorView(asset: asset)
        }
        .sheet(item: $editingLiability) { liability in
            LiabilityEditorView(liability: liability)
        }
        .confirmationDialog(
            "Izbriši premoženje?",
            isPresented: Binding(
                get: { assetToDelete != nil },
                set: { if !$0 { assetToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) {
                if let assetToDelete { delete(assetToDelete) }
            }
            Button("Prekliči", role: .cancel) { assetToDelete = nil }
        } message: {
            Text("Postavka bo trajno izbrisana. Če jo želiš samo skriti, jo raje arhiviraj.")
        }
        .confirmationDialog(
            "Izbriši obveznost?",
            isPresented: Binding(
                get: { liabilityToDelete != nil },
                set: { if !$0 { liabilityToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) {
                if let liabilityToDelete { delete(liabilityToDelete) }
            }
            Button("Prekliči", role: .cancel) { liabilityToDelete = nil }
        } message: {
            Text("Postavka bo trajno izbrisana. Če jo želiš samo skriti, jo raje arhiviraj.")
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

    @ViewBuilder
    private func assetRow(_ asset: Asset) -> some View {
        NavigationLink {
            AssetDetailView(asset: asset)
        } label: {
            HStack(spacing: 12) {
                itemIcon(asset.type.systemImage, tint: .teal)

                VStack(alignment: .leading, spacing: 3) {
                    Text(asset.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(assetSubtitle(asset))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 12)

                Text(protectedMoney(asset.currentValue, currencyCode: asset.currencyCode))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
            }
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                setArchived(!asset.isArchived, asset: asset)
            } label: {
                Label(asset.isArchived ? "Aktiviraj" : "Arhiviraj", systemImage: asset.isArchived ? "arrow.uturn.backward" : "archivebox")
            }
            .tint(asset.isArchived ? .green : .orange)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                assetToDelete = asset
            } label: {
                Label("Izbriši", systemImage: "trash")
            }

            Button {
                editingAsset = asset
            } label: {
                Label("Uredi", systemImage: "pencil")
            }
        }
    }

    @ViewBuilder
    private func liabilityRow(_ liability: Liability) -> some View {
        NavigationLink {
            LiabilityDetailView(liability: liability)
        } label: {
            HStack(spacing: 12) {
                itemIcon(liability.type.systemImage, tint: .red)

                VStack(alignment: .leading, spacing: 3) {
                    Text(liability.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(liabilitySubtitle(liability))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 12)

                Text(protectedMoney(liability.currentBalance, currencyCode: liability.currencyCode))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.red)
                    .monospacedDigit()
            }
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                setArchived(!liability.isArchived, liability: liability)
            } label: {
                Label(liability.isArchived ? "Aktiviraj" : "Arhiviraj", systemImage: liability.isArchived ? "arrow.uturn.backward" : "archivebox")
            }
            .tint(liability.isArchived ? .green : .orange)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                liabilityToDelete = liability
            } label: {
                Label("Izbriši", systemImage: "trash")
            }

            Button {
                editingLiability = liability
            } label: {
                Label("Uredi", systemImage: "pencil")
            }
        }
    }

    private func wealthLine(_ title: String, value: Decimal, systemImage: String) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(protectedMoney(value))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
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

    private func itemIcon(_ systemImage: String, tint: Color) -> some View {
        Image(systemName: systemImage)
            .font(.headline)
            .foregroundStyle(tint)
            .frame(width: 38, height: 38)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private func assetSubtitle(_ asset: Asset) -> String {
        var parts = [asset.type.title]
        parts.append(asset.valuationDate.formatted(date: .abbreviated, time: .omitted))
        if !asset.isIncludedInNetWorth { parts.append("ni v neto premoženju") }
        return parts.joined(separator: " · ")
    }

    private func liabilitySubtitle(_ liability: Liability) -> String {
        var parts = [liability.type.title]
        parts.append(liability.balanceDate.formatted(date: .abbreviated, time: .omitted))
        if let rate = liability.interestRate {
            parts.append("\(NSDecimalNumber(decimal: rate).stringValue) %")
        }
        if !liability.isIncludedInNetWorth { parts.append("ni v neto premoženju") }
        return parts.joined(separator: " · ")
    }

    private func protectedMoney(_ value: Decimal, currencyCode: String? = nil) -> String {
        amountsHidden ? "******" : MoneyFormatter.string(value, currencyCode: currencyCode ?? baseCurrency)
    }

    private func setArchived(_ archived: Bool, asset: Asset) {
        do {
            try ManualWealthHistoryService.recordArchiveState(
                archived: archived,
                for: asset,
                context: modelContext
            )
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Arhiviranje premoženja ni uspelo: \(error.localizedDescription)"
        }
    }

    private func setArchived(_ archived: Bool, liability: Liability) {
        do {
            try ManualWealthHistoryService.recordArchiveState(
                archived: archived,
                for: liability,
                context: modelContext
            )
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Arhiviranje obveznosti ni uspelo: \(error.localizedDescription)"
        }
    }

    private func delete(_ asset: Asset) {
        for snapshot in assetValueSnapshots where snapshot.asset?.id == asset.id {
            modelContext.delete(snapshot)
        }
        modelContext.delete(asset)
        assetToDelete = nil
        saveContext(errorPrefix: "Brisanje premoženja ni uspelo")
    }

    private func delete(_ liability: Liability) {
        for snapshot in liabilityBalanceSnapshots where snapshot.liability?.id == liability.id {
            modelContext.delete(snapshot)
        }
        modelContext.delete(liability)
        liabilityToDelete = nil
        saveContext(errorPrefix: "Brisanje obveznosti ni uspelo")
    }

    private func saveContext(errorPrefix: String) {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "\(errorPrefix): \(error.localizedDescription)"
        }
    }
}
