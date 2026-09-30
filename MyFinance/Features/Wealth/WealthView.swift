import Foundation
import SwiftData
import SwiftUI

struct WealthView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    @Query(sort: [SortDescriptor(\Account.sortOrder), SortDescriptor(\Account.createdAt)])
    private var accounts: [Account]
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

    private var activeAccounts: [Account] { accounts.filter { !$0.isArchived } }
    private var activeAssets: [Asset] { assets.filter { !$0.isArchived } }
    private var archivedAssets: [Asset] { assets.filter(\.isArchived) }
    private var activeLiabilities: [Liability] { liabilities.filter { !$0.isArchived } }
    private var archivedLiabilities: [Liability] { liabilities.filter(\.isArchived) }

    private var archivedItemCount: Int {
        archivedAssets.count + archivedLiabilities.count
    }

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
            summarySection
            accountsSection
            assetsSection
            liabilitiesSection
            archivedSection
        }
        .navigationTitle("Neto premoženje")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showNewAsset = true
                    } label: {
                        Label("Dodaj drugo premoženje", systemImage: "house.and.flag")
                    }

                    Button {
                        showNewLiability = true
                    } label: {
                        Label("Dodaj obveznost", systemImage: "creditcard")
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

    private var summarySection: some View {
        Section {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Neto premoženje")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(protectedMoney(summary.netWorth))
                        .font(.title.bold())
                        .monospacedDigit()
                }

                Divider()

                HStack(spacing: 16) {
                    summaryMetric(
                        title: "Sredstva",
                        value: summary.grossAssets,
                        systemImage: "plus.circle.fill",
                        tint: .green
                    )

                    Divider()
                        .frame(height: 42)

                    summaryMetric(
                        title: "Obveznosti",
                        value: summary.totalLiabilities,
                        systemImage: "minus.circle.fill",
                        tint: .red
                    )
                }
            }
            .padding(.vertical, 6)
        } footer: {
            Text("Neto premoženje je vse, kar imaš, zmanjšano za vse, kar dolguješ.")
        }
    }

    private var accountsSection: some View {
        Section {
            if activeAccounts.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Dodaj račun, da začneš spremljati svoje stanje.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    NavigationLink {
                        AccountListView()
                    } label: {
                        Label("Dodaj ali upravljaj račune", systemImage: "plus.circle")
                    }
                }
                .padding(.vertical, 4)
            } else {
                ForEach(activeAccounts) { account in
                    accountRow(account)
                }
            }
        } header: {
            Text("Računi")
        } footer: {
            Text("TRR, varčevanje, gotovina in investicijski računi so vsi del tvojega premoženja.")
        }
    }

    private var assetsSection: some View {
        Section {
            if activeAssets.isEmpty {
                Button {
                    showNewAsset = true
                } label: {
                    Label("Dodaj drugo premoženje", systemImage: "plus.circle")
                }
            } else {
                ForEach(activeAssets) { asset in
                    assetRow(asset)
                }
            }
        } header: {
            Text("Drugo premoženje")
        } footer: {
            if activeAssets.isEmpty {
                Text("Neobvezno. Sem lahko dodaš npr. nepremičnino, vozilo ali drugo vrednejše premoženje.")
            }
        }
    }

    private var liabilitiesSection: some View {
        Section {
            if activeLiabilities.isEmpty {
                Button {
                    showNewLiability = true
                } label: {
                    Label("Dodaj obveznost", systemImage: "plus.circle")
                }
            } else {
                ForEach(activeLiabilities) { liability in
                    liabilityRow(liability)
                }
            }
        } header: {
            Text("Obveznosti")
        } footer: {
            if activeLiabilities.isEmpty {
                Text("Neobvezno. Dodaj kredit ali drug dolg, da bo neto premoženje bolj natančno.")
            }
        }
    }

    @ViewBuilder
    private var archivedSection: some View {
        if archivedItemCount > 0 {
            Section {
                DisclosureGroup {
                    ForEach(archivedAssets) { asset in
                        assetRow(asset)
                            .opacity(0.68)
                    }

                    ForEach(archivedLiabilities) { liability in
                        liabilityRow(liability)
                            .opacity(0.68)
                    }
                } label: {
                    Label("Arhivirano (\(archivedItemCount))", systemImage: "archivebox")
                }
            }
        }
    }

    private func summaryMetric(
        title: String,
        value: Decimal,
        systemImage: String,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)

            Text(protectedMoney(value))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func accountRow(_ account: Account) -> some View {
        NavigationLink {
            AccountDetailView(account: account)
        } label: {
            HStack(spacing: 12) {
                AccountIconBadge(
                    account: account,
                    size: 38,
                    cornerRadius: 11,
                    font: .headline
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(account.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(account.type.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 12)

                let balance = FinanceCalculator.balance(
                    for: account,
                    transactions: transactions,
                    investmentTransactions: investmentTransactions,
                    snapshots: balanceSnapshots
                )

                Text(protectedMoney(balance, currencyCode: account.currencyCode))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(balance < 0 ? Color.red : Color.primary)
                    .monospacedDigit()
            }
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
    }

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
                Label(
                    asset.isArchived ? "Aktiviraj" : "Arhiviraj",
                    systemImage: asset.isArchived ? "arrow.uturn.backward" : "archivebox"
                )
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
                Label(
                    liability.isArchived ? "Aktiviraj" : "Arhiviraj",
                    systemImage: liability.isArchived ? "arrow.uturn.backward" : "archivebox"
                )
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

    private func itemIcon(_ systemImage: String, tint: Color) -> some View {
        Image(systemName: systemImage)
            .font(.headline)
            .foregroundStyle(tint)
            .frame(width: 38, height: 38)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private func assetSubtitle(_ asset: Asset) -> String {
        asset.isIncludedInNetWorth
            ? asset.type.title
            : "\(asset.type.title) · ni vključeno"
    }

    private func liabilitySubtitle(_ liability: Liability) -> String {
        liability.isIncludedInNetWorth
            ? liability.type.title
            : "\(liability.type.title) · ni vključeno"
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
