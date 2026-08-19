import Foundation
import SwiftData

@MainActor
enum SeedService {
    static func seedIfNeeded(context: ModelContext) {
        do {
            let descriptor = FetchDescriptor<Category>()
            let existing = try context.fetch(descriptor)

            if existing.isEmpty {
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

                try context.save()
                return
            }

            var needsSave = false
            for category in existing {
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
}
