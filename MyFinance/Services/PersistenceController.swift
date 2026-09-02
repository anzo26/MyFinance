import SwiftData

enum PersistenceController {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = MyFinanceSchema.make()
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )

        // V2 model additions, including optional investment settlement metadata,
        // use automatic lightweight migration. No staged SchemaMigrationPlan is
        // needed while V2 remains unreleased on main.
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }
}
