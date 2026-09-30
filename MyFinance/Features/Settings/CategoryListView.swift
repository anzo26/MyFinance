import SwiftUI
import SwiftData

struct CategoryListView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\Category.typeRawValue), SortDescriptor(\Category.sortOrder)])
    private var categories: [Category]

    @Query private var transactions: [FinanceTransaction]
    @Query private var recurringTransactions: [RecurringTransaction]

    @State private var showEditor = false
    @State private var editingCategory: Category?
    @State private var categoryPendingDeletion: Category?
    @State private var persistenceErrorMessage: String?
    @State private var showArchivedCategories = false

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
            ToolbarItemGroup(placement: .topBarTrailing) {
                EditButton()

                Button {
                    showEditor = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj kategorijo")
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

    private func dependencySummary(for category: Category) -> CategoryDependencySummary {
        DataIntegrityService.dependencies(
            for: category,
            transactions: transactions,
            recurringTransactions: recurringTransactions
        )
    }

    private func usageCount(for category: Category) -> Int {
        let dependencies = dependencySummary(for: category)
        return dependencies.transactionCount + dependencies.recurringTransactionCount
    }

    private func isUsed(_ category: Category) -> Bool {
        dependencySummary(for: category).hasDependencies
    }

    private func archive(_ category: Category) {
        category.isArchived = true
        normalizeActiveSortOrder(for: category.type)
        saveChanges(errorPrefix: "Arhiviranje ni uspelo")
    }

    private func restore(_ category: Category) {
        category.isArchived = false
        category.sortOrder = nextActiveSortOrder(for: category.type, excluding: category.id)
        saveChanges(errorPrefix: "Obnovitev ni uspela")
    }

    private func delete(_ category: Category) {
        guard !isUsed(category) else {
            persistenceErrorMessage = "Kategorija \"\(category.name)\" je uporabljena v transakcijah ali ponavljajočih pravilih. Namesto brisanja jo arhiviraj, da ostanejo podatki pravilno povezani."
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
            ForEach(activeCategories(for: type)) { category in
                activeCategoryRow(category)
            }
            .onMove { source, destination in
                moveCategories(type: type, from: source, to: destination)
            }
        }
    }


    private func activeCategories(for type: CategoryType) -> [Category] {
        categories
            .filter { $0.type == type && !$0.isArchived }
            .sorted { lhs, rhs in
                if lhs.sortOrder == rhs.sortOrder {
                    return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                }
                return lhs.sortOrder < rhs.sortOrder
            }
    }

    private func moveCategories(
        type: CategoryType,
        from source: IndexSet,
        to destination: Int
    ) {
        var reordered = activeCategories(for: type)
        reordered.move(fromOffsets: source, toOffset: destination)

        for (index, category) in reordered.enumerated() {
            category.sortOrder = index
        }

        saveChanges(errorPrefix: "Vrstnega reda ni mogoče shraniti")
    }

    private func normalizeActiveSortOrder(for type: CategoryType) {
        for (index, category) in activeCategories(for: type).enumerated() {
            category.sortOrder = index
        }
    }

    private func nextActiveSortOrder(
        for type: CategoryType,
        excluding excludedID: UUID? = nil
    ) -> Int {
        activeCategories(for: type)
            .filter { $0.id != excludedID }
            .map(\.sortOrder)
            .max()
            .map { $0 + 1 } ?? 0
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
            Button {
                withAnimation {
                    showArchivedCategories.toggle()
                }
            } label: {
                HStack {
                    Label("Arhivirane kategorije", systemImage: "archivebox")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(archivedCategories.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Image(systemName: showArchivedCategories ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)

            if showArchivedCategories {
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
            }
        }
    }

}

private struct CategoryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\Category.typeRawValue), SortDescriptor(\Category.sortOrder)])
    private var allCategories: [Category]
    @Query private var transactions: [FinanceTransaction]
    @Query private var recurringTransactions: [RecurringTransaction]

    let category: Category?

    @State private var name: String
    @State private var icon: String
    @State private var type: CategoryType
    @State private var selectedColor: CategoryColor
    @State private var saveErrorMessage: String?
    @State private var isIconPickerPresented = false

    private var existingCategoryIsUsed: Bool {
        guard let category else { return false }
        return DataIntegrityService.dependencies(
            for: category,
            transactions: transactions,
            recurringTransactions: recurringTransactions
        ).hasDependencies
    }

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
                Section {
                    TextField("Ime", text: $name)
                    Picker("Vrsta", selection: $type) {
                        ForEach(CategoryType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    .disabled(existingCategoryIsUsed)
                } header: {
                    Text("Kategorija")
                } footer: {
                    if existingCategoryIsUsed {
                        Text("Vrste uporabljene kategorije ni mogoče spremeniti, ker bi obstoječe transakcije ali ponavljajoča pravila postala neveljavna.")
                    }
                }

                Section("Videz") {
                    Button {
                        isIconPickerPresented = true
                    } label: {
                        HStack(spacing: 12) {
                            CategoryIconBadge(
                                systemImage: icon.isEmpty ? "tag" : icon,
                                color: selectedColor.color,
                                size: 38,
                                cornerRadius: 11,
                                font: .headline
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Ikona")
                                    .foregroundStyle(.primary)
                                Text("Izberi iz seznama")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Odpre vizualni izbor ikon")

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
            .sheet(isPresented: $isIconPickerPresented) {
                CategoryIconPickerView(type: type, tint: selectedColor.color, selection: $icon)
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

        guard !cleanedName.isEmpty else {
            saveErrorMessage = "Vnesi ime kategorije."
            return
        }

        if let category, existingCategoryIsUsed, category.type != type {
            saveErrorMessage = "Vrste uporabljene kategorije ni mogoče spremeniti. Kategorijo lahko arhiviraš in ustvariš novo z drugo vrsto."
            return
        }

        if let category {
            let typeChanged = category.type != type
            category.name = cleanedName
            category.icon = cleanedIcon.isEmpty ? "tag" : cleanedIcon
            category.type = type
            category.colorKey = selectedColor.rawValue

            if typeChanged {
                category.sortOrder = nextSortOrder(for: type, excluding: category.id)
            }
        } else {
            modelContext.insert(Category(
                name: cleanedName,
                icon: cleanedIcon.isEmpty ? "tag" : cleanedIcon,
                type: type,
                sortOrder: nextSortOrder(for: type),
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

    private func nextSortOrder(
        for type: CategoryType,
        excluding excludedID: UUID? = nil
    ) -> Int {
        let highest = allCategories
            .filter { $0.type == type && $0.id != excludedID }
            .map(\.sortOrder)
            .max() ?? -1
        return highest + 1
    }
}
