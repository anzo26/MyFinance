import SwiftUI

struct LiabilityDetailView: View {
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    let liability: Liability
    @State private var showEditor = false
    @State private var showBalanceEditor = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: liability.type.systemImage)
                            .font(.title2)
                            .foregroundStyle(.red)
                        Spacer()
                        if liability.isArchived {
                            Text("Arhivirano")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                    }

                    Text(liability.name)
                        .font(.title3.bold())

                    Text(amountsHidden ? "******" : MoneyFormatter.string(liability.currentBalance, currencyCode: liability.currencyCode))
                        .font(.title2.bold())
                        .monospacedDigit()

                    Text("Posodobljeno \(liability.balanceDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section {
                Button {
                    showBalanceEditor = true
                } label: {
                    Label("Posodobi stanje dolga", systemImage: "arrow.clockwise")
                }

                NavigationLink {
                    LiabilityBalanceHistoryView(liability: liability)
                } label: {
                    Label("Zgodovina dolga", systemImage: "clock.arrow.circlepath")
                }
            }

            Section("Podrobnosti") {
                LabeledContent("Vrsta", value: liability.type.title)

                if !liability.isIncludedInNetWorth {
                    Label("Ni vključeno v neto premoženje", systemImage: "eye.slash")
                        .foregroundStyle(.secondary)
                }

                if let originalAmount = liability.originalAmount {
                    LabeledContent(
                        "Prvotni znesek",
                        value: amountsHidden
                            ? "******"
                            : MoneyFormatter.string(originalAmount, currencyCode: liability.currencyCode)
                    )
                }

                if let interestRate = liability.interestRate {
                    LabeledContent(
                        "Obrestna mera",
                        value: "\(NSDecimalNumber(decimal: interestRate).stringValue) %"
                    )
                }

                if let monthlyPayment = liability.monthlyPayment {
                    LabeledContent(
                        "Mesečni obrok",
                        value: amountsHidden
                            ? "******"
                            : MoneyFormatter.string(monthlyPayment, currencyCode: liability.currencyCode)
                    )
                }

                if let maturityDate = liability.maturityDate {
                    LabeledContent(
                        "Zapadlost",
                        value: maturityDate.formatted(date: .abbreviated, time: .omitted)
                    )
                }
            }

            if !liability.note.isEmpty {
                Section("Opomba") {
                    Text(liability.note)
                        .textSelection(.enabled)
                }
            }
        }
        .navigationTitle("Obveznost")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Uredi") { showEditor = true }
            }
        }
        .sheet(isPresented: $showEditor) {
            LiabilityEditorView(liability: liability)
        }
        .sheet(isPresented: $showBalanceEditor) {
            LiabilityBalanceSnapshotEditorView(liability: liability)
        }
    }
}
