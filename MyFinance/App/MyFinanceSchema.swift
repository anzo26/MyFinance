import SwiftData

/// SwiftData schema used by the released V1 through V1.5.4 app.
///
/// The schema version is intentionally independent from the marketing version.
/// The original unversioned `Schema` used SwiftData's default 1.0.0 version, so
/// this definition must continue to describe the exact set of models that were
/// already stored on users' devices before V2.
enum MyFinanceSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version {
        Schema.Version(1, 0, 0)
    }

    static var models: [any PersistentModel.Type] {
        [
            Account.self,
            Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self,
            FinancialGoal.self
        ]
    }
}

/// First V2 schema. It is additive: existing V1 models are unchanged and the
/// first wealth models are introduced as new entities.
enum MyFinanceSchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version {
        Schema.Version(2, 0, 0)
    }

    static var models: [any PersistentModel.Type] {
        MyFinanceSchemaV1.models + [
            Asset.self,
            Liability.self
        ]
    }
}

enum MyFinanceMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [
            MyFinanceSchemaV1.self,
            MyFinanceSchemaV2.self
        ]
    }

    static var stages: [MigrationStage] {
        [migrateV1ToV2]
    }

    private static let migrateV1ToV2 = MigrationStage.lightweight(
        fromVersion: MyFinanceSchemaV1.self,
        toVersion: MyFinanceSchemaV2.self
    )
}
