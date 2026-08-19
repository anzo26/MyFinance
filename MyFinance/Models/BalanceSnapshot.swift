import Foundation
import SwiftData

@Model
final class BalanceSnapshot: Identifiable {
    @Attribute(.unique) var id: UUID
    var date: Date
    var balance: Decimal
    @Relationship(deleteRule: .nullify) var account: Account?

    init(
        id: UUID = UUID(),
        account: Account? = nil,
        date: Date = .now,
        balance: Decimal
    ) {
        self.id = id
        self.account = account
        self.date = date
        self.balance = balance
    }
}
