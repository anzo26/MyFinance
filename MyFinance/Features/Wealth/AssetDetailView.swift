import SwiftUI

struct AssetDetailView: View {
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    let asset: Asset
    @State private var showEditor = false
    @State private var showValueEditor = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: asset.type.systemImage)
                            .font(.title2)
                            .foregroundStyle(.teal)
                        Spacer()
                        if asset.isArchived {
                            Text("Arhivirano")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                    }

                    Text(asset.name)
                        .font(.title3.bold())

                    Text(amountsHidden ? "******" : MoneyFormatter.string(asset.currentValue, currencyCode: asset.currencyCode))
                        .font(.title2.bold())
                        .monospacedDigit()

                    Text("Posodobljeno \(asset.valuationDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section {
                Button {
                    showValueEditor = true
                } label: {
                    Label("Posodobi vrednost", systemImage: "arrow.clockwise")
                }

                NavigationLink {
                    AssetValueHistoryView(asset: asset)
                } label: {
                    Label("Zgodovina vrednosti", systemImage: "clock.arrow.circlepath")
                }
            }

            Section("Podrobnosti") {
                LabeledContent("Vrsta", value: asset.type.title)

                if !asset.isIncludedInNetWorth {
                    Label("Ni vključeno v neto premoženje", systemImage: "eye.slash")
                        .foregroundStyle(.secondary)
                }

                if let purchaseValue = asset.purchaseValue {
                    LabeledContent(
                        "Nakupna vrednost",
                        value: amountsHidden
                            ? "******"
                            : MoneyFormatter.string(purchaseValue, currencyCode: asset.currencyCode)
                    )
                }

                if let purchaseDate = asset.purchaseDate {
                    LabeledContent(
                        "Datum nakupa",
                        value: purchaseDate.formatted(date: .abbreviated, time: .omitted)
                    )
                }
            }

            if !asset.note.isEmpty {
                Section("Opomba") {
                    Text(asset.note)
                        .textSelection(.enabled)
                }
            }
        }
        .navigationTitle("Premoženje")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Uredi") { showEditor = true }
            }
        }
        .sheet(isPresented: $showEditor) {
            AssetEditorView(asset: asset)
        }
        .sheet(isPresented: $showValueEditor) {
            AssetValueSnapshotEditorView(asset: asset)
        }
    }
}
