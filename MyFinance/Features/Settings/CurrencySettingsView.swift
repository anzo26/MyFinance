import SwiftUI
import SwiftData

struct CurrencySettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppStorageKeys.baseCurrency) private var baseCurrency = "EUR"
    @Query private var accounts: [Account]
    @Query private var goals: [FinancialGoal]
    @Query private var assets: [Asset]
    @Query private var liabilities: [Liability]
    @Query private var holdings: [Holding]

    @State private var pendingCurrency: String?
    @State private var showConfirmation = false
    @State private var saveErrorMessage: String?

    private let currencies = ["EUR", "USD", "GBP", "CHF"]

    var body: some View {
        List {
            Section {
                ForEach(currencies, id: \.self) { currency in
                    Button {
                        if currency != baseCurrency {
                            pendingCurrency = currency
                            showConfirmation = true
                        }
                    } label: {
                        HStack {
                            Text(currency)
                                .foregroundStyle(.primary)
                            Spacer()
                            if currency == baseCurrency {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } header: {
                Text("Privzeta valuta")
            } footer: {
                Text("Aplikacija ne uporablja menjalnih tečajev. Sprememba posodobi oznako valute računov, ciljev, premoženja, obveznosti in investicij; številčnih vrednosti ne pretvarja.")
            }
        }
        .navigationTitle("Valuta")
        .alert("Spremeni valuto?", isPresented: $showConfirmation) {
            Button("Prekliči", role: .cancel) {
                pendingCurrency = nil
            }
            Button("Spremeni") {
                applyCurrencyChange()
            }
        } message: {
            Text("Obstoječi zneski ne bodo pretvorjeni po menjalnem tečaju.")
        }
        .alert(
            "Valute ni mogoče spremeniti",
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

    private func applyCurrencyChange() {
        guard let pendingCurrency else { return }
        let updatedAt = Date.now
        for account in accounts {
            account.currencyCode = pendingCurrency
        }
        for goal in goals {
            goal.currencyCode = pendingCurrency
            goal.updatedAt = updatedAt
        }
        for asset in assets {
            asset.currencyCode = pendingCurrency
            asset.updatedAt = updatedAt
        }
        for liability in liabilities {
            liability.currencyCode = pendingCurrency
            liability.updatedAt = updatedAt
        }
        for holding in holdings {
            holding.currencyCode = pendingCurrency
            holding.updatedAt = updatedAt
        }

        do {
            try modelContext.save()
            baseCurrency = pendingCurrency
            self.pendingCurrency = nil
        } catch {
            modelContext.rollback()
            saveErrorMessage = "Shranjevanje ni uspelo: \(error.localizedDescription)"
            self.pendingCurrency = nil
        }
    }
}
