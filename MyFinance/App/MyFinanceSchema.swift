import SwiftData

/// The single current SwiftData schema for the in-development V2 app.
///
/// V2 has not shipped from `main` yet, so the Foundation, Wealth and investment milestones are development steps rather than released
/// persistence versions. The current milestone adds `HoldingPriceSnapshot` as
/// an additive model, which SwiftData/Core Data can migrate automatically.
/// Keeping one current schema avoids staged-schema checksum collisions while
/// V2 is still being developed.
enum MyFinanceSchema {
    static let version = Schema.Version(3, 2, 0)

    static var models: [any PersistentModel.Type] {
        [
            Account.self,
            Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self,
            FinancialGoal.self,
            Asset.self,
            Liability.self,
            Holding.self,
            InvestmentTransaction.self,
            HoldingPriceSnapshot.self
        ]
    }

    static func make() -> Schema {
        Schema(models, version: version)
    }
}
