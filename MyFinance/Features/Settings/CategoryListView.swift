import SwiftUI
import SwiftData

struct CategoryListView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\Category.typeRawValue), SortDescriptor(\Category.sortOrder)])
    private var categories: [Category]

    @Query private var transactions: [FinanceTransaction]

    @State private var showEditor = false
    @State private var editingCategory: Category?
    @State private var categoryPendingDeletion: Category?
    @State private var persistenceErrorMessage: String?

    private var archivedCategories: [Category] {
        categories
            .filter(\.isArchived)
            .sorted { lhs, rhs in
                if lhs.typeRawValue == rhs.typeRawValue {
                    return lhs.sortOrder < rhs.sortOrder
                }
                return lhs.typeRawValue < rhs.typeRawValue
            }
    }

    var body: some View {
        List {
            categorySection(type: .expense)
            categorySection(type: .income)

            if !archivedCategories.isEmpty {
                archivedSection
            }
        }
        .navigationTitle("Kategorije")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            CategoryEditorView()
        }
        .sheet(item: $editingCategory) { category in
            CategoryEditorView(category: category)
        }
        .alert(
            "Izbriši kategorijo?",
            isPresented: Binding(
                get: { categoryPendingDeletion != nil },
                set: { if !$0 { categoryPendingDeletion = nil } }
            )
        ) {
            Button("Prekliči", role: .cancel) {
                categoryPendingDeletion = nil
            }

            Button("Izbriši", role: .destructive) {
                guard let category = categoryPendingDeletion else { return }
                delete(category)
                categoryPendingDeletion = nil
            }
        } message: {
            if let category = categoryPendingDeletion {
                Text("Kategorija \"\(category.name)\" bo trajno izbrisana. Tega dejanja ni mogoče razveljaviti.")
            }
        }
        .alert(
            "Kategorije ni mogoče spremeniti",
            isPresented: Binding(
                get: { persistenceErrorMessage != nil },
                set: { if !$0 { persistenceErrorMessage = nil } }
            )
        ) {
            Button("V redu", role: .cancel) {
                persistenceErrorMessage = nil
            }
        } message: {
            Text(persistenceErrorMessage ?? "")
        }
    }

    private func usageCount(for category: Category) -> Int {
        transactions.reduce(into: 0) { count, transaction in
            if transaction.category?.id == category.id {
                count += 1
            }
        }
    }

    private func isUsed(_ category: Category) -> Bool {
        usageCount(for: category) > 0
    }

    private func archive(_ category: Category) {
        category.isArchived = true
        saveChanges(errorPrefix: "Arhiviranje ni uspelo")
    }

    private func restore(_ category: Category) {
        category.isArchived = false
        saveChanges(errorPrefix: "Obnovitev ni uspela")
    }

    private func delete(_ category: Category) {
        guard !isUsed(category) else {
            persistenceErrorMessage = "Kategorija \"\(category.name)\" je uporabljena v transakcijah. Namesto brisanja jo arhiviraj, da ostane zgodovina pravilna."
            return
        }

        modelContext.delete(category)
        saveChanges(errorPrefix: "Brisanje ni uspelo")
    }

    private func saveChanges(errorPrefix: String) {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "\(errorPrefix): \(error.localizedDescription)"
        }
    }

    @ViewBuilder
    private func categorySection(type: CategoryType) -> some View {
        Section(type.title == "Odhodek" ? "Odhodki" : "Prihodki") {
            ForEach(categories.filter { $0.type == type && !$0.isArchived }) { category in
                activeCategoryRow(category)
            }
        }
    }

    private func activeCategoryRow(_ category: Category) -> some View {
        HStack(spacing: 12) {
            CategoryIconBadge(
                systemImage: category.icon,
                color: category.displayColor
            )

            Text(category.name)
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            editingCategory = category
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if !isUsed(category) {
                Button("Izbriši", role: .destructive) {
                    categoryPendingDeletion = category
                }
            }

            Button("Arhiviraj") {
                archive(category)
            }
            .tint(.orange)
        }
    }

    private var archivedSection: some View {
        Section {
            ForEach(archivedCategories) { category in
                let count = usageCount(for: category)

                HStack(spacing: 12) {
                    CategoryIconBadge(
                        systemImage: category.icon,
                        color: category.displayColor
                    )
                    .opacity(0.65)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(category.name)
                            .foregroundStyle(.primary)

                        Text(count > 0 ? "\(category.type.title) · v uporabi" : category.type.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    editingCategory = category
                }
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    Button("Obnovi") {
                        restore(category)
                    }
                    .tint(.green)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    if count == 0 {
                        Button("Izbriši", role: .destructive) {
                            categoryPendingDeletion = category
                        }
                    }
                }
            }
        } header: {
            Text("Arhivirane")
        } footer: {
            Text("Arhivirane kategorije se ne prikazujejo pri novih transakcijah. Kategorije, ki so že uporabljene v zgodovini, lahko obnoviš, ne pa trajno izbrišeš.")
        }
    }
}

private struct CategoryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let category: Category?

    @State private var name: String
    @State private var icon: String
    @State private var type: CategoryType
    @State private var selectedColor: CategoryColor
    @State private var saveErrorMessage: String?

    private let colorColumns = Array(
        repeating: GridItem(.flexible(), spacing: 10),
        count: 6
    )

    init(category: Category? = nil) {
        self.category = category
        _name = State(initialValue: category?.name ?? "")
        _icon = State(initialValue: category?.icon ?? "tag")
        _type = State(initialValue: category?.type ?? .expense)
        _selectedColor = State(initialValue: category?.categoryColor ?? .orange)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Kategorija") {
                    TextField("Ime", text: $name)
                    Picker("Vrsta", selection: $type) {
                        ForEach(CategoryType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                }

                Section("Videz") {
                    HStack(spacing: 12) {
                        TextField("SF Symbol", text: $icon)

                        CategoryIconBadge(
                            systemImage: icon.isEmpty ? "tag" : icon,
                            color: selectedColor.color,
                            size: 38,
                            cornerRadius: 11,
                            font: .headline
                        )
                    }

                    LazyVGrid(columns: colorColumns, spacing: 12) {
                        ForEach(CategoryColor.allCases) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(color.color.opacity(0.16))
                                        .frame(width: 36, height: 36)

                                    Circle()
                                        .stroke(
                                            selectedColor == color ? color.color : color.color.opacity(0.25),
                                            lineWidth: selectedColor == color ? 2 : 1
                                        )
                                        .frame(width: 36, height: 36)

                                    if selectedColor == color {
                                        Image(systemName: "checkmark")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(color.color)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(color.title)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(category == nil ? "Nova kategorija" : "Uredi kategorijo")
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
                "Kategorije ni mogoče shraniti",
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

    private func save() {
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedIcon = icon.trimmingCharacters(in: .whitespacesAndNewlines)

        if let category {
            category.name = cleanedName
            category.icon = cleanedIcon.isEmpty ? "tag" : cleanedIcon
            category.type = type
            category.colorKey = selectedColor.rawValue
        } else {
            modelContext.insert(Category(
                name: cleanedName,
                icon: cleanedIcon.isEmpty ? "tag" : cleanedIcon,
                type: type,
                colorKey: selectedColor.rawValue
            ))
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
