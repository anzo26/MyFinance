import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppStorageKeys.biometricsEnabled) private var biometricsEnabled = false
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @AppStorage(AppStorageKeys.defaultTransactionAccountID) private var defaultTransactionAccountID = ""
    @AppStorage(AppStorageKeys.appearanceMode) private var appearanceMode = AppAppearance.system.rawValue

    @Query private var accounts: [Account]
    @Query private var categories: [Category]
    @Query private var transactions: [FinanceTransaction]
    @Query private var snapshots: [BalanceSnapshot]
    @Query private var recurringTransactions: [RecurringTransaction]
    @Query private var goals: [FinancialGoal]
    @Query private var assets: [Asset]
    @Query private var liabilities: [Liability]
    @Query private var holdings: [Holding]
    @Query private var investmentTransactions: [InvestmentTransaction]
    @Query private var holdingPriceSnapshots: [HoldingPriceSnapshot]
    @Query private var assetValueSnapshots: [AssetValueSnapshot]
    @Query private var liabilityBalanceSnapshots: [LiabilityBalanceSnapshot]

    @State private var backupDocument: BackupDocument?
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var passwordPurpose: BackupPasswordPurpose?
    @State private var pendingEncryptedImportData: Data?
    @State private var pendingRestorePayload: BackupPayload?
    @State private var showRestoreConfirmation = false
    @State private var isBackupWorking = false
    @State private var statusMessage: String?
    @State private var showStatus = false
    @State private var showDefaultAccountPicker = false

    private let biometricService = BiometricAuthService()

    private var activeAccounts: [Account] {
        accounts
            .filter { !$0.isArchived }
            .sorted { lhs, rhs in
                if lhs.sortOrder == rhs.sortOrder {
                    return lhs.createdAt < rhs.createdAt
                }
                return lhs.sortOrder < rhs.sortOrder
            }
    }

    private var selectedDefaultAccount: Account? {
        guard !defaultTransactionAccountID.isEmpty else { return nil }
        return activeAccounts.first { $0.id.uuidString == defaultTransactionAccountID }
    }

    private var appVersionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return build.isEmpty ? version : "\(version) (\(build))"
    }

    private var defaultAccountPickerPopover: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Privzeti račun")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
                LazyVStack(spacing: 4) {
                    Button {
                        defaultTransactionAccountID = ""
                        showDefaultAccountPicker = false
                    } label: {
                        HStack(spacing: 12) {
                            AccountTypeIconBadge(
                                type: .checking,
                                size: 38,
                                cornerRadius: 11
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Samodejno (TRR)")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("Uporabi TRR ali prvi aktivni račun")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 12)

                            if selectedDefaultAccount == nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(AccountType.checking.displayColor)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            AccountType.checking.displayColor.opacity(selectedDefaultAccount == nil ? 0.10 : 0.001),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)

                    ForEach(activeAccounts) { account in
                        Button {
                            defaultTransactionAccountID = account.id.uuidString
                            showDefaultAccountPicker = false
                        } label: {
                            AccountSelectionRow(
                                account: account,
                                isSelected: selectedDefaultAccount?.id == account.id
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
            }
        }
        .frame(width: 330)
        .frame(maxHeight: 430)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Upravljanje") {
                    NavigationLink {
                        AccountListView()
                    } label: {
                        Label("Računi", systemImage: "wallet.bifold")
                    }

                    NavigationLink {
                        CategoryListView()
                    } label: {
                        Label("Kategorije", systemImage: "tag")
                    }


                    NavigationLink {
                        WealthView()
                    } label: {
                        Label("Neto premoženje", systemImage: "chart.pie")
                    }

                    NavigationLink {
                        CurrencySettingsView()
                    } label: {
                        LabeledContent {
                            Text(baseCurrency)
                                .foregroundStyle(.secondary)
                        } label: {
                            Label("Valuta", systemImage: "eurosign.circle")
                        }
                    }
                }

                Section {
                    Picker(selection: $appearanceMode) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Label(appearance.title, systemImage: appearance.systemImage)
                                .tag(appearance.rawValue)
                        }
                    } label: {
                        Label("Videz aplikacije", systemImage: "circle.lefthalf.filled")
                    }
                    .pickerStyle(.menu)
                } header: {
                    Text("Videz")
                } footer: {
                    Text("Sistemsko sledi videzu iPhona. Svetlo ali Temno prisilita izbrani videz samo za My Finance.")
                }

                Section {
                    Button {
                        showDefaultAccountPicker.toggle()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "creditcard")
                                .foregroundStyle(selectedDefaultAccount?.displayColor ?? AccountType.checking.displayColor)

                            Text("Privzeti račun")
                                .foregroundStyle(.primary)

                            Spacer(minLength: 12)

                            if let selectedDefaultAccount {
                                AccountIconBadge(
                                    account: selectedDefaultAccount,
                                    size: 28,
                                    cornerRadius: 8,
                                    font: .caption.weight(.semibold)
                                )

                                Text(selectedDefaultAccount.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            } else {
                                Text("Samodejno (TRR)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(activeAccounts.isEmpty)
                    .popover(isPresented: $showDefaultAccountPicker, arrowEdge: .top) {
                        defaultAccountPickerPopover
                            .presentationCompactAdaptation(.popover)
                    }
                } header: {
                    Text("Hiter vnos")
                } footer: {
                    Text("Pri novi transakciji aplikacija samodejno predizbere TRR. Če TRR ni na voljo, uporabi prvi aktivni račun. Tukaj lahko izbereš drug privzeti račun.")
                }

                Section {
                    NavigationLink {
                        StatementExportView()
                    } label: {
                        Label("Izpiski", systemImage: "doc.text")
                    }
                } header: {
                    Text("Podatki")
                } footer: {
                    Text("Ustvari mesečni, letni ali celotni PDF izpisek prihodkov, odhodkov in prenosov.")
                }

                Section {
                    Toggle("Face ID / zaklep naprave", isOn: Binding(
                        get: { biometricsEnabled },
                        set: { enabled in
                            if enabled {
                                if biometricService.canAuthenticate() {
                                    biometricsEnabled = true
                                } else {
                                    statusMessage = "Preverjanje identitete na tej napravi trenutno ni na voljo."
                                    showStatus = true
                                }
                            } else {
                                biometricsEnabled = false
                            }
                        }
                    ))
                } header: {
                    Text("Varnost")
                } footer: {
                    Text("Ko je vklopljeno, aplikacija ob ponovnem odpiranju zahteva preverjanje identitete naprave.")
                }

                Section {
                    Button {
                        passwordPurpose = .export
                    } label: {
                        HStack {
                            Label("Izvozi šifriran backup", systemImage: "lock.doc")
                            Spacer()
                            if isBackupWorking {
                                SwiftUI.ProgressView()
                            }
                        }
                    }
                    .disabled(isBackupWorking)

                    Button {
                        isImporting = true
                    } label: {
                        Label("Obnovi iz šifriranega backupa", systemImage: "square.and.arrow.down")
                    }
                    .disabled(isBackupWorking)
                } header: {
                    Text("Backup in podatki")
                } footer: {
                    Text("Backup je zaščiten z geslom. V9 vključuje investicije, poravnave, zgodovino cen ter celotno zgodovino vrednosti premoženja in obveznosti. Geslo se ne shrani v aplikacijo; brez njega backupa ni mogoče obnoviti. Face ID, videz in nastavitev skritih zneskov ostanejo vezani na napravo.")
                }

                Section("O aplikaciji") {
                    LabeledContent("Različica", value: appVersionText)
                    LabeledContent("Shranjevanje", value: "Lokalno / SwiftData")
                    LabeledContent("Backup", value: "Šifriran · V9")
                    LabeledContent("Bančne povezave", value: "Ne")
                    LabeledContent("Strežnik", value: "Ne")
                }
            }
            .navigationTitle("Nastavitve")
            .sheet(item: $passwordPurpose) { purpose in
                BackupPasswordSheet(purpose: purpose) { password in
                    switch purpose {
                    case .export:
                        beginEncryptedExport(password: password)
                    case .restore:
                        prepareEncryptedRestore(password: password)
                    }
                }
            }
            .fileExporter(
                isPresented: $isExporting,
                document: backupDocument,
                contentType: .data,
                defaultFilename: backupFilename
            ) { result in
                backupDocument = nil
                switch result {
                case .success:
                    statusMessage = "Šifriran backup je bil uspešno izvožen. Geslo shrani na varno mesto."
                case .failure(let error):
                    statusMessage = "Izvoz ni uspel: \(error.localizedDescription)"
                }
                showStatus = true
            }
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.data],
                allowsMultipleSelection: false
            ) { result in
                selectBackupForImport(result)
            }
            .alert("Obnovi backup?", isPresented: $showRestoreConfirmation) {
                Button("Prekliči", role: .cancel) {
                    pendingRestorePayload = nil
                }
                Button("Obnovi in zamenjaj", role: .destructive) {
                    performRestore()
                }
            } message: {
                Text("Vsi trenutni lokalni računi, kategorije, transakcije, ponavljajoče transakcije, cilji, premoženje, obveznosti, investicije, investicijske transakcije, zgodovina cen, zgodovina vrednosti premoženja in dolgov ter posnetki stanja bodo zamenjani. Obnovita se tudi osnovna valuta in privzeti račun za hiter vnos. Tega koraka ni mogoče razveljaviti.")
            }
            .alert("My Finance", isPresented: $showStatus) {
                Button("V redu", role: .cancel) { }
            } message: {
                Text(statusMessage ?? "")
            }
        }
    }

    private var backupFilename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "MyFinance-Backup-\(formatter.string(from: .now)).myfinancebackup"
    }

    private func beginEncryptedExport(password: String) {
        do {
            let payloadData = try BackupService.makePayloadData(
                accounts: accounts,
                categories: categories,
                transactions: transactions,
                snapshots: snapshots,
                recurringTransactions: recurringTransactions,
                goals: goals,
                assets: assets,
                liabilities: liabilities,
                holdings: holdings,
                investmentTransactions: investmentTransactions,
                holdingPriceSnapshots: holdingPriceSnapshots,
                assetValueSnapshots: assetValueSnapshots,
                liabilityBalanceSnapshots: liabilityBalanceSnapshots,
                baseCurrency: baseCurrency,
                defaultTransactionAccountID: selectedDefaultAccount?.id
            )
            isBackupWorking = true

            Task { @MainActor in
                do {
                    let encryptedData = try await Task.detached(priority: .userInitiated) {
                        try BackupService.encryptPayloadData(payloadData, password: password)
                    }.value

                    backupDocument = BackupDocument(data: encryptedData)
                    isBackupWorking = false
                    isExporting = true
                } catch {
                    isBackupWorking = false
                    statusMessage = "Backupa ni bilo mogoče šifrirati: \(error.localizedDescription)"
                    showStatus = true
                }
            }
        } catch {
            statusMessage = "Backupa ni bilo mogoče pripraviti: \(error.localizedDescription)"
            showStatus = true
        }
    }

    private func selectBackupForImport(_ result: Result<[URL], Error>) {
        do {
            let urls = try result.get()
            guard let url = urls.first else { return }

            let didStart = url.startAccessingSecurityScopedResource()
            defer {
                if didStart { url.stopAccessingSecurityScopedResource() }
            }

            pendingEncryptedImportData = try Data(contentsOf: url)
            passwordPurpose = .restore
        } catch {
            statusMessage = "Backup datoteke ni bilo mogoče prebrati: \(error.localizedDescription)"
            showStatus = true
        }
    }

    private func prepareEncryptedRestore(password: String) {
        guard let encryptedData = pendingEncryptedImportData else {
            statusMessage = "Najprej izberi backup datoteko."
            showStatus = true
            return
        }

        isBackupWorking = true
        Task { @MainActor in
            do {
                let payloadData = try await Task.detached(priority: .userInitiated) {
                    try BackupService.decryptPayloadData(encryptedData, password: password)
                }.value
                let payload = try BackupService.decodePayloadData(payloadData)

                pendingEncryptedImportData = nil
                pendingRestorePayload = payload
                isBackupWorking = false
                showRestoreConfirmation = true
            } catch {
                isBackupWorking = false
                statusMessage = "Backupa ni bilo mogoče odpreti: \(error.localizedDescription)"
                showStatus = true
            }
        }
    }

    private func performRestore() {
        guard let payload = pendingRestorePayload else { return }

        do {
            try BackupService.restore(payload: payload, context: modelContext)

            if let restoredCurrency = BackupService.preferredBaseCurrency(from: payload) {
                baseCurrency = restoredCurrency
            }
            if let restoredDefaultAccountID = BackupService.preferredDefaultAccountID(from: payload) {
                defaultTransactionAccountID = restoredDefaultAccountID.uuidString
            } else {
                defaultTransactionAccountID = ""
            }

            pendingRestorePayload = nil
            statusMessage = "Šifriran backup je bil uspešno obnovljen."
        } catch {
            pendingRestorePayload = nil
            statusMessage = "Obnova ni uspela: \(error.localizedDescription)"
        }
        showStatus = true
    }
}

private enum BackupPasswordPurpose: String, Identifiable {
    case export
    case restore

    var id: String { rawValue }

    var title: String {
        switch self {
        case .export:
            "Zaščiti backup"
        case .restore:
            "Odpri backup"
        }
    }
}

private struct BackupPasswordSheet: View {
    @Environment(\.dismiss) private var dismiss

    let purpose: BackupPasswordPurpose
    let onSubmit: (String) -> Void

    @State private var password = ""
    @State private var passwordConfirmation = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Geslo", text: $password)
                        .textContentType(purpose == .export ? .newPassword : .password)

                    if purpose == .export {
                        SecureField("Ponovi geslo", text: $passwordConfirmation)
                            .textContentType(.newPassword)
                    }
                } header: {
                    Text(purpose == .export ? "Geslo za backup" : "Geslo backupa")
                } footer: {
                    if purpose == .export {
                        Text("Uporabi najmanj \(BackupService.minimumBackupPasswordLength) znakov. Geslo ni shranjeno v aplikaciji, zato ga brez varne kopije ni mogoče obnoviti.")
                    } else {
                        Text("Vnesi isto geslo, ki si ga določil ob izvozu backupa.")
                    }
                }

                if purpose == .export, !passwordConfirmation.isEmpty, password != passwordConfirmation {
                    Section {
                        Label("Gesli se ne ujemata.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(purpose.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(purpose == .export ? "Šifriraj" : "Odpri") {
                        let submittedPassword = password
                        dismiss()
                        onSubmit(submittedPassword)
                    }
                    .disabled(!canSubmit)
                }
            }
        }
    }

    private var canSubmit: Bool {
        switch purpose {
        case .export:
            password.count >= BackupService.minimumBackupPasswordLength
                && password == passwordConfirmation
        case .restore:
            !password.isEmpty
        }
    }
}
