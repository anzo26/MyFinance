import SwiftUI

struct CategoryIconPickerView: View {
    @Environment(\.dismiss) private var dismiss

    let type: CategoryType
    let tint: Color
    @Binding var selection: String

    @State private var searchText = ""

    private let columns = [
        GridItem(.adaptive(minimum: 86), spacing: 12)
    ]

    private var recommendedOptions: [CategoryIconOption] {
        CategoryIconCatalog.recommended(for: type)
    }

    private var allOptions: [CategoryIconOption] {
        CategoryIconCatalog.all(for: type)
    }

    private var additionalOptions: [CategoryIconOption] {
        let recommendedIDs = Set(recommendedOptions.map(\.id))
        return allOptions.filter { !recommendedIDs.contains($0.id) }
    }

    private var currentCustomOption: CategoryIconOption? {
        guard !selection.isEmpty,
              !allOptions.contains(where: { $0.systemName == selection }) else {
            return nil
        }
        return CategoryIconOption(selection, "Trenutna ikona")
    }

    private var searchResults: [CategoryIconOption] {
        CategoryIconCatalog.search(searchText, for: type)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        if let currentCustomOption {
                            iconSection(
                                title: "Trenutna izbira",
                                options: [currentCustomOption]
                            )
                        }

                        iconSection(
                            title: type == .expense ? "Predlagane za odhodke" : "Predlagane za prihodke",
                            options: recommendedOptions
                        )

                        iconSection(
                            title: "Ostale ikone",
                            options: additionalOptions
                        )
                    } else if searchResults.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                            Text("Ni rezultatov")
                                .font(.headline)
                            Text("Poskusi z drugim izrazom, na primer hrana, avto, dom, zdravje, plača ali darilo.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 56)
                    } else {
                        iconSection(title: "Rezultati", options: searchResults)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 16)
            }
            .navigationTitle("Izberi ikono")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Išči ikono")
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zapri") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func iconSection(
        title: String,
        options: [CategoryIconOption]
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(options) { option in
                    iconButton(option)
                }
            }
        }
    }

    private func iconButton(_ option: CategoryIconOption) -> some View {
        let isSelected = selection == option.systemName

        return Button {
            selection = option.systemName
            dismiss()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isSelected ? tint.opacity(0.16) : Color.secondary.opacity(0.08))
                        .frame(width: 52, height: 52)

                    Image(systemName: option.systemName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(tint)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, tint)
                            .offset(x: 5, y: -5)
                    }
                }

                Text(option.title)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title)
        .accessibilityValue(isSelected ? "Izbrano" : "")
    }
}

struct CategoryIconOption: Identifiable, Hashable {
    let systemName: String
    let title: String
    let keywords: [String]

    var id: String { systemName }

    init(
        _ systemName: String,
        _ title: String,
        keywords: [String] = []
    ) {
        self.systemName = systemName
        self.title = title
        self.keywords = keywords
    }
}

enum CategoryIconCatalog {
    static func recommended(for type: CategoryType) -> [CategoryIconOption] {
        switch type {
        case .expense:
            expenseRecommended
        case .income:
            incomeRecommended
        }
    }

    static func all(for type: CategoryType) -> [CategoryIconOption] {
        unique(recommended(for: type) + commonOptions)
    }

    static func search(
        _ query: String,
        for type: CategoryType
    ) -> [CategoryIconOption] {
        let normalizedQuery = normalize(query)
        guard !normalizedQuery.isEmpty else { return all(for: type) }

        return all(for: type).filter { option in
            let searchableText = ([option.title, option.systemName] + option.keywords)
                .map(normalize)
                .joined(separator: " ")
            return searchableText.contains(normalizedQuery)
        }
    }

    private static let expenseRecommended: [CategoryIconOption] = [
        .init("fork.knife", "Hrana", keywords: ["restavracija", "kosilo", "večerja"]),
        .init("cart.fill", "Živila", keywords: ["trgovina", "market", "nakup hrane"]),
        .init("house.fill", "Stanovanje", keywords: ["dom", "najemnina", "hiša"]),
        .init("car.fill", "Avto", keywords: ["vozilo", "prevoz"]),
        .init("bus.fill", "Avtobus", keywords: ["prevoz", "javni prevoz"]),
        .init("tram.fill", "Javni prevoz", keywords: ["vlak", "tramvaj"]),
        .init("fuelpump.fill", "Gorivo", keywords: ["bencin", "dizel"]),
        .init("bag.fill", "Nakupi", keywords: ["shopping", "trgovina"]),
        .init("creditcard.fill", "Računi", keywords: ["položnice", "plačilo"]),
        .init("film.fill", "Zabava", keywords: ["kino", "film"]),
        .init("gamecontroller.fill", "Igre", keywords: ["gaming", "zabava"]),
        .init("cross.case.fill", "Zdravje", keywords: ["zdravnik", "lekarna"]),
        .init("figure.run", "Šport", keywords: ["fitnes", "rekreacija"]),
        .init("airplane", "Potovanja", keywords: ["dopust", "počitnice", "letalo"]),
        .init("graduationcap.fill", "Izobraževanje", keywords: ["šola", "tečaj", "faks"]),
        .init("pawprint.fill", "Ljubljenčki", keywords: ["pes", "mačka", "žival"]),
        .init("gift.fill", "Darila", keywords: ["darilo", "rojstni dan"]),
        .init("phone.fill", "Telefon", keywords: ["mobilni", "naročnina"]),
        .init("wifi", "Internet", keywords: ["naročnina", "omrežje"]),
        .init("ellipsis.circle.fill", "Drugo", keywords: ["ostalo"])
    ]

    private static let incomeRecommended: [CategoryIconOption] = [
        .init("briefcase.fill", "Plača", keywords: ["služba", "delo", "salary"]),
        .init("banknote.fill", "Bonus", keywords: ["nagrada", "denar"]),
        .init("chart.line.uptrend.xyaxis", "Donos", keywords: ["dobiček", "investicije"]),
        .init("chart.pie.fill", "Dividende", keywords: ["dividenda", "investicije"]),
        .init("building.columns.fill", "Obresti", keywords: ["banka", "varčevanje"]),
        .init("house.fill", "Najemnina", keywords: ["oddajanje", "nepremičnina"]),
        .init("arrow.uturn.backward.circle.fill", "Povračilo", keywords: ["refund", "vračilo"]),
        .init("gift.fill", "Darilo", keywords: ["darila"]),
        .init("person.2.fill", "Družina", keywords: ["partner", "starši"]),
        .init("laptopcomputer", "Dodatno delo", keywords: ["freelance", "projekt", "honorar"]),
        .init("plus.circle.fill", "Drugi prihodki", keywords: ["ostalo", "drugo"])
    ]

    private static let commonOptions: [CategoryIconOption] = [
        .init("tag.fill", "Splošno", keywords: ["kategorija", "oznaka"]),
        .init("cup.and.saucer.fill", "Kava", keywords: ["pijača", "lokal"]),
        .init("takeoutbag.and.cup.and.straw.fill", "Hitra hrana", keywords: ["dostava", "malica"]),
        .init("bed.double.fill", "Prenočišče", keywords: ["hotel", "apartma"]),
        .init("bicycle", "Kolo", keywords: ["prevoz", "šport"]),
        .init("ferry.fill", "Ladja", keywords: ["prevoz", "trajekt"]),
        .init("tshirt.fill", "Oblačila", keywords: ["obleka", "moda"]),
        .init("shippingbox.fill", "Dostava", keywords: ["paket", "pošta"]),
        .init("book.fill", "Knjige", keywords: ["branje", "izobraževanje"]),
        .init("music.note", "Glasba", keywords: ["koncert", "streaming"]),
        .init("ticket.fill", "Vstopnice", keywords: ["dogodek", "koncert", "kino"]),
        .init("camera.fill", "Fotografija", keywords: ["foto", "kamera"]),
        .init("heart.fill", "Osebno", keywords: ["nega", "wellness"]),
        .init("scissors", "Frizer", keywords: ["striženje", "nega"]),
        .init("paintbrush.fill", "Dom in oprema", keywords: ["prenova", "dekoracija"]),
        .init("wrench.and.screwdriver.fill", "Vzdrževanje", keywords: ["servis", "popravilo"]),
        .init("hammer.fill", "Popravila", keywords: ["orodje", "servis"]),
        .init("bolt.fill", "Elektrika", keywords: ["energija", "račun"]),
        .init("drop.fill", "Voda", keywords: ["komunala", "račun"]),
        .init("flame.fill", "Ogrevanje", keywords: ["plin", "energija"]),
        .init("shield.fill", "Zavarovanje", keywords: ["polica", "varnost"]),
        .init("doc.text.fill", "Davki", keywords: ["davek", "dokument"]),
        .init("building.2.fill", "Podjetje", keywords: ["posel", "firma"]),
        .init("storefront.fill", "Prodaja", keywords: ["trgovina", "prihodek"]),
        .init("tray.and.arrow.down.fill", "Prejeto", keywords: ["nakazilo", "priliv"]),
        .init("star.fill", "Nagrada", keywords: ["bonus", "dosežek"]),
        .init("leaf.fill", "Narava", keywords: ["vrt", "okolje"]),
        .init("circle.grid.2x2.fill", "Razno", keywords: ["ostalo", "drugo"])
    ]

    private static func unique(_ options: [CategoryIconOption]) -> [CategoryIconOption] {
        var seen = Set<String>()
        return options.filter { seen.insert($0.systemName).inserted }
    }

    private static func normalize(_ value: String) -> String {
        value
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
