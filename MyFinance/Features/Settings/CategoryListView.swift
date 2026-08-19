import SwiftUI
import SwiftData

struct CategoryListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Category.typeRawValue), SortDescriptor(\Category.sortOrder)])
    private var categories: [Category]

    @State private var showEditor = false
    @State private var editingCategory: Category?
    @State private var persistenceErrorMessage: String?

    var body: some View {
        List {
            categorySection(type: .expense)
            categorySection(type: .income)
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
            "Kategorije ni mogoče arhivirati",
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

    private func archive(_ category: Category) {
        category.isArchived = true
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Arhiviranje ni uspelo: \(error.localizedDescription)"
        }
    }

    @ViewBuilder
    private func categorySection(type: CategoryType) -> some View {
        Section(type.title == "Odhodek" ? "Odhodki" : "Prihodki") {
            ForEach(categories.filter { $0.type == type && !$0.isArchived }) { category in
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
                .swipeActions(edge: .trailing) {
                    Button("Arhiviraj") {
                        archive(category)
                    }
                    .tint(.orange)
                }
            }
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
