import SwiftUI
import SwiftData

struct AccountEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"

    @Query private var holdings: [Holding]
    @Query private var investmentTransactions: [InvestmentTransaction]

    let account: Account?

    @State private var name: String
    @State private var type: AccountType
    @State private var openingBalance: Decimal
    @State private var showTypePicker = false
    @State private var saveErrorMessage: String?

    init(account: Account? = nil) {
        self.account = account
        _name = State(initialValue: account?.name ?? "")
        _type = State(initialValue: account?.type ?? .checking)
        _openingBalance = State(initialValue: account?.openingBalance ?? 0)
    }

    private var linkedHoldingCount: Int {
        guard let account else { return 0 }
        return holdings.filter { $0.account?.id == account.id }.count
    }

    private var linkedSettlementCount: Int {
        guard let account else { return 0 }
        return investmentTransactions.filter { $0.account?.id == account.id }.count
    }

    private var accountTypeLockedToInvestments: Bool {
        account?.type == .investments && (linkedHoldingCount > 0 || linkedSettlementCount > 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Ime računa", text: $name)
                    Button {
                        showTypePicker.toggle()
                    } label: {
                        HStack(spacing: 12) {
                            AccountTypeIconBadge(
                                type: type,
                                size: 32,
                                cornerRadius: 9,
                                font: .caption.weight(.semibold)
                            )

                            Text("Vrsta")
                                .foregroundStyle(.primary)

                            Spacer(minLength: 12)

                            Text(type.title)
                                .foregroundStyle(.secondary)

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showTypePicker, arrowEdge: .top) {
                        accountTypePickerPopover
                            .presentationCompactAdaptation(.popover)
                    }
                } header: {
                    Text("Račun")
                } footer: {
                    if accountTypeLockedToInvestments {
                        Text("Ta račun je povezan z investicijsko zgodovino, zato mora ostati vrste Investicije. Pred spremembo vrste prestavi pozicije in poravnave na drug račun.")
                    }
                }

                Section {
                    TextField("0,00", value: $openingBalance, format: .number)
                        .keyboardType(.decimalPad)
                    LabeledContent("Valuta", value: account?.currencyCode ?? baseCurrency)
                } header: {
                    Text(type == .investments ? "Začetna vrednost" : "Začetno stanje")
                } footer: {
                    if type == .investments {
                        Text("Vpiši trenutno skupno vrednost, ki jo vidiš pri brokerju. Kasneje jo samo posodabljaš na investicijskem računu.")
                    } else {
                        Text("Začetno stanje ni prihodek. Uporabi dejansko stanje računa v trenutku, ko ga dodaš v aplikacijo.")
                    }
                }
            }
            .navigationTitle(account == nil ? "Nov račun" : "Uredi račun")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Prekliči") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Shrani") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert(
                "Računa ni mogoče shraniti",
                isPresented: Binding(
                    get: { saveErrorMessage != nil },
                    set: { if !$0 { saveErrorMessage = nil } }
                )
            ) {
                Button("V redu", role: .cancel) { saveErrorMessage = nil }
            } message: {
                Text(saveErrorMessage ?? "")
            }
        }
    }

    private var accountTypePickerPopover: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Vrsta računa")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Divider()

            LazyVStack(spacing: 4) {
                ForEach(AccountType.allCases) { accountType in
                    Button {
                        type = accountType
                        showTypePicker = false
                    } label: {
                        AccountTypeSelectionRow(
                            type: accountType,
                            isSelected: type == accountType
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(accountTypeLockedToInvestments && accountType != .investments)
                }
            }
            .padding(8)
        }
        .frame(width: 300)
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        if accountTypeLockedToInvestments, type != .investments {
            saveErrorMessage = "Račun je povezan z investicijsko zgodovino in mora ostati vrste Investicije."
            return
        }

        if let account {
            account.name = trimmedName
            account.type = type
            account.openingBalance = openingBalance
        } else {
            let newAccount = Account(
                name: trimmedName,
                type: type,
                currencyCode: baseCurrency,
                openingBalance: openingBalance
            )
            modelContext.insert(newAccount)
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
        }
    }
}
