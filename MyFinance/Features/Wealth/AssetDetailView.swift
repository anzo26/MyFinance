import SwiftUI

struct AssetDetailView: View {
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false

    let asset: Asset
    @State private var showEditor = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: asset.type.systemImage)
                            .font(.title2)
                            .foregroundStyle(.teal)
                        Spacer()
                        Text(asset.isArchived ? "Arhivirano" : "Aktivno")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(asset.isArchived ? Color.orange : Color.green)
                    }

                    Text(asset.name)
                        .font(.title3.bold())

                    Text(amountsHidden ? "******" : MoneyFormatter.string(asset.currentValue, currencyCode: asset.currencyCode))
                        .font(.title2.bold())
                        .monospacedDigit()

                    Text("Vrednost na dan \(asset.valuationDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("Pregled") {
                LabeledContent("Vrsta", value: asset.type.title)
                LabeledContent("V neto premoženju", value: asset.isIncludedInNetWorth ? "Da" : "Ne")
                if let purchaseValue = asset.purchaseValue {
                    LabeledContent("Nakupna vrednost", value: amountsHidden ? "******" : MoneyFormatter.string(purchaseValue, currencyCode: asset.currencyCode))
                }
                if let purchaseDate = asset.purchaseDate {
                    LabeledContent("Datum nakupa", value: purchaseDate.formatted(date: .abbreviated, time: .omitted))
                }
            }

            Section {
                NavigationLink {
                    AssetValueHistoryView(asset: asset)
                } label: {
                    Label("Zgodovina vrednosti", systemImage: "chart.line.uptrend.xyaxis")
                }
            } footer: {
                Text("Datirane cenitve omogočajo pravilen zgodovinski izračun neto premoženja.")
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
    }
}
