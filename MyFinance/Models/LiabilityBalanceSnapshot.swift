import Foundation
import SwiftData

/// Dated outstanding balance of a manually maintained liability.
@Model
final class LiabilityBalanceSnapshot: Identifiable {
    @Attribute(.unique) var id: UUID
    var balance: Decimal
    var date: Date
    var sourceRawValue: String
    var note: String
    var liability: Liability?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        balance: Decimal,
        date: Date = .now,
        source: ManualWealthSnapshotSource = .manual,
        note: String = "",
        liability: Liability? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.balance = balance.magnitude
        self.date = date
        self.sourceRawValue = source.rawValue
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.liability = liability
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var source: ManualWealthSnapshotSource {
        get { ManualWealthSnapshotSource(rawValue: sourceRawValue) ?? .manual }
        set { sourceRawValue = newValue.rawValue }
    }
}
