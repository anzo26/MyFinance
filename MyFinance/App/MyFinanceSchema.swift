import SwiftData

/// The single current SwiftData schema for My Finance V2.
///
/// V2.0.0 shipped with schema 3.3.0. V2.0.1 is a presentation-layer
/// simplification and intentionally does not change persistence models. The
/// additive V2 history models remain on the same current schema without a
/// staged migration plan.
enum MyFinanceSchema {
    static let version = Schema.Version(3, 3, 0)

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
            HoldingPriceSnapshot.self,
            AssetValueSnapshot.self,
            LiabilityBalanceSnapshot.self
        ]
    }

    static func make() -> Schema {
        Schema(models, version: version)
    }
}
