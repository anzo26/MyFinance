import Foundation
import SwiftData

enum RecurrenceFrequency: String, Codable, CaseIterable, Identifiable {
    case weekly
    case everyTwoWeeks
    case monthly
    case quarterly
    case yearly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weekly: "Tedensko"
        case .everyTwoWeeks: "Na 2 tedna"
        case .monthly: "Mesečno"
        case .quarterly: "Četrtletno"
        case .yearly: "Letno"
        }
    }

    var systemImage: String {
        switch self {
        case .weekly: "calendar.day.timeline.left"
        case .everyTwoWeeks: "calendar.badge.clock"
        case .monthly: "calendar"
        case .quarterly: "calendar.badge.plus"
        case .yearly: "calendar.circle"
        }
    }
}

@Model
final class RecurringTransaction: Identifiable {
    @Attribute(.unique) var id: UUID
    var typeRawValue: String
    var amount: Decimal
    var note: String
    var frequencyRawValue: String

    /// Original schedule anchor. It preserves rules such as "the 31st of the month"
    /// when a shorter month temporarily moves an occurrence to the 28th/29th.
    var anchorDate: Date

    /// The next occurrence waiting to be confirmed by the user.
    var nextDueDate: Date

    /// Last occurrence that was converted into a real FinanceTransaction.
    var lastGeneratedDate: Date?
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify) var account: Account?
    @Relationship(deleteRule: .nullify) var transferAccount: Account?
    @Relationship(deleteRule: .nullify) var category: Category?

    init(
        id: UUID = UUID(),
        type: TransactionType,
        amount: Decimal,
        note: String = "",
        frequency: RecurrenceFrequency,
        anchorDate: Date,
        nextDueDate: Date? = nil,
        lastGeneratedDate: Date? = nil,
        isActive: Bool = true,
        account: Account? = nil,
        transferAccount: Account? = nil,
        category: Category? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.typeRawValue = type.rawValue
        self.amount = amount.magnitude
        self.note = note
        self.frequencyRawValue = frequency.rawValue
        self.anchorDate = anchorDate
        self.nextDueDate = nextDueDate ?? anchorDate
        self.lastGeneratedDate = lastGeneratedDate
        self.isActive = isActive
        self.account = account
        self.transferAccount = transferAccount
        self.category = category
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: TransactionType {
        get { TransactionType(rawValue: typeRawValue) ?? .expense }
        set { typeRawValue = newValue.rawValue }
    }

    var frequency: RecurrenceFrequency {
        get { RecurrenceFrequency(rawValue: frequencyRawValue) ?? .monthly }
        set { frequencyRawValue = newValue.rawValue }
    }

    var displayTitle: String {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNote.isEmpty {
            return trimmedNote
        }

        switch type {
        case .expense, .income:
            return category?.name ?? type.title
        case .transfer:
            if let source = account?.name, let destination = transferAccount?.name {
                return "\(source) → \(destination)"
            }
            return type.title
        }
    }
}
