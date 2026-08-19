import Foundation
import SwiftData

@MainActor
enum SeedService {
    static func seedIfNeeded(context: ModelContext) {
        do {
            let descriptor = FetchDescriptor<Category>()
            let existing = try context.fetch(descriptor)
            let defaultsAlreadySeeded = UserDefaults.standard.bool(
                forKey: AppStorageKeys.hasSeededDefaultCategories
            )

            // Existing installations already contain the seeded categories.
            // Mark the migration as completed without inserting duplicates.
            if !defaultsAlreadySeeded {
                if existing.isEmpty {
                    insertDefaultCategories(context: context)
                    try context.save()
                }

                UserDefaults.standard.set(
                    true,
                    forKey: AppStorageKeys.hasSeededDefaultCategories
                )
            }

            // Keep the existing V1 color migration for older stores.
            let currentCategories = try context.fetch(descriptor)
            var needsSave = false

            for category in currentCategories {
                guard category.colorKey == nil || CategoryColor(rawValue: category.colorKey ?? "") == nil else {
                    continue
                }

                category.colorKey = CategoryColor.suggested(
                    for: category.name,
                    type: category.type,
                    sortOrder: category.sortOrder
                ).rawValue
                needsSave = true
            }

            if needsSave {
                try context.save()
            }
        } catch {
            assertionFailure("Privzetih kategorij ni bilo mogoče ustvariti ali posodobiti: \(error)")
        }
    }

    private static func insertDefaultCategories(context: ModelContext) {
        let expenseCategories: [(String, String, CategoryColor)] = [
            ("Hrana", "fork.knife", .orange),
            ("Stanovanje", "house", .purple),
            ("Prevoz", "car", .blue),
            ("Zabava", "gamecontroller", .indigo),
            ("Zdravje", "heart", .mint),
            ("Nakupi", "bag", .pink),
            ("Naročnine", "repeat", .cyan),
            ("Izobraževanje", "book", .yellow),
            ("Drugo", "ellipsis.circle", .slate)
        ]

        let incomeCategories: [(String, String, CategoryColor)] = [
            ("Plača", "briefcase", .green),
            ("Bonus", "gift", .teal),
            ("Obresti", "percent", .cyan),
            ("Drugo", "ellipsis.circle", .green)
        ]

        for (index, item) in expenseCategories.enumerated() {
            context.insert(Category(
                name: item.0,
                icon: item.1,
                type: .expense,
                sortOrder: index,
                colorKey: item.2.rawValue
            ))
        }

        for (index, item) in incomeCategories.enumerated() {
            context.insert(Category(
                name: item.0,
                icon: item.1,
                type: .income,
                sortOrder: index,
                colorKey: item.2.rawValue
            ))
        }
    }
}
