import SwiftData

enum PersistenceController {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = MyFinanceSchema.make()
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )

        // Holdings and investment transactions are additive entities. SwiftData
        // performs the required lightweight migration automatically, so no staged
        // SchemaMigrationPlan is needed while V2 remains unreleased.
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }
}
