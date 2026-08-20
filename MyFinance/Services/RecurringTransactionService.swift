import Foundation
import SwiftData

enum RecurringTransactionService {
    static func dueRules(
        _ rules: [RecurringTransaction],
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) -> [RecurringTransaction] {
        let today = calendar.startOfDay(for: date)

        return rules
            .filter { rule in
                rule.isActive && calendar.startOfDay(for: rule.nextDueDate) <= today
            }
            .sorted { $0.nextDueDate < $1.nextDueDate }
    }

    static func isDue(
        _ rule: RecurringTransaction,
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        guard rule.isActive else { return false }
        return calendar.startOfDay(for: rule.nextDueDate) <= calendar.startOfDay(for: date)
    }

    /// Converts exactly one due occurrence into a real transaction and advances
    /// the schedule in the same SwiftData save boundary.
    @MainActor
    @discardableResult
    static func confirmNextOccurrence(
        for rule: RecurringTransaction,
        context: ModelContext,
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) throws -> FinanceTransaction {
        guard rule.isActive else {
            throw RecurringTransactionError.inactiveRule
        }
        guard isDue(rule, asOf: date, calendar: calendar) else {
            throw RecurringTransactionError.notDueYet
        }

        try validate(rule, calendar: calendar)

        let occurrenceDate = calendar.startOfDay(for: rule.nextDueDate)
        let transaction = FinanceTransaction(
            type: rule.type,
            amount: rule.amount,
            date: occurrenceDate,
            note: rule.note.trimmingCharacters(in: .whitespacesAndNewlines),
            account: rule.account,
            transferAccount: rule.type == .transfer ? rule.transferAccount : nil,
            category: rule.type == .transfer ? nil : rule.category
        )

        context.insert(transaction)
        rule.lastGeneratedDate = occurrenceDate
        rule.nextDueDate = nextDate(
            after: occurrenceDate,
            anchorDate: rule.anchorDate,
            frequency: rule.frequency,
            calendar: calendar
        )
        rule.updatedAt = .now

        do {
            try context.save()
            return transaction
        } catch {
            context.rollback()
            throw RecurringTransactionError.persistenceFailed(error.localizedDescription)
        }
    }

    /// Advances one due occurrence without creating a FinanceTransaction.
    /// Useful when a planned payment did not actually happen.
    @MainActor
    static func skipNextOccurrence(
        for rule: RecurringTransaction,
        context: ModelContext,
        asOf date: Date = .now,
        calendar: Calendar = .current
    ) throws {
        guard rule.isActive else {
            throw RecurringTransactionError.inactiveRule
        }
        guard isDue(rule, asOf: date, calendar: calendar) else {
            throw RecurringTransactionError.notDueYet
        }

        let occurrenceDate = calendar.startOfDay(for: rule.nextDueDate)
        rule.nextDueDate = nextDate(
            after: occurrenceDate,
            anchorDate: rule.anchorDate,
            frequency: rule.frequency,
            calendar: calendar
        )
        rule.updatedAt = .now

        do {
            try context.save()
        } catch {
            context.rollback()
            throw RecurringTransactionError.persistenceFailed(error.localizedDescription)
        }
    }

    /// Calculates the following due date while preserving the original schedule
    /// anchor. Example: Jan 31 -> Feb 28/29 -> Mar 31.
    static func nextDate(
        after date: Date,
        anchorDate: Date,
        frequency: RecurrenceFrequency,
        calendar: Calendar = .current
    ) -> Date {
        switch frequency {
        case .weekly:
            return startOfDay(
                calendar.date(byAdding: .day, value: 7, to: date) ?? date,
                calendar: calendar
            )

        case .everyTwoWeeks:
            return startOfDay(
                calendar.date(byAdding: .day, value: 14, to: date) ?? date,
                calendar: calendar
            )

        case .monthly:
            return dateByAddingMonths(
                1,
                to: date,
                anchorDate: anchorDate,
                calendar: calendar
            )

        case .quarterly:
            return dateByAddingMonths(
                3,
                to: date,
                anchorDate: anchorDate,
                calendar: calendar
            )

        case .yearly:
            return dateByAddingYear(
                to: date,
                anchorDate: anchorDate,
                calendar: calendar
            )
        }
    }

    static func validationIssue(
        for rule: RecurringTransaction,
        calendar: Calendar = .current
    ) -> String? {
        do {
            try validate(rule, calendar: calendar)
            return nil
        } catch let error as RecurringTransactionError {
            return error.errorDescription
        } catch {
            return error.localizedDescription
        }
    }

    private static func validate(
        _ rule: RecurringTransaction,
        calendar: Calendar
    ) throws {
        guard rule.amount > 0 else {
            throw RecurringTransactionError.invalidAmount
        }

        guard let account = rule.account else {
            throw RecurringTransactionError.missingAccount
        }
        guard !account.isArchived else {
            throw RecurringTransactionError.archivedAccount(account.name)
        }

        let dueDay = calendar.startOfDay(for: rule.nextDueDate)
        let accountStartDay = calendar.startOfDay(for: account.createdAt)
        guard dueDay >= accountStartDay else {
            throw RecurringTransactionError.dateBeforeAccountStart(account.name)
        }

        switch rule.type {
        case .transfer:
            guard let destination = rule.transferAccount else {
                throw RecurringTransactionError.missingTransferAccount
            }
            guard !destination.isArchived else {
                throw RecurringTransactionError.archivedAccount(destination.name)
            }
            guard destination.id != account.id else {
                throw RecurringTransactionError.sameTransferAccount
            }

            let destinationStartDay = calendar.startOfDay(for: destination.createdAt)
            guard dueDay >= destinationStartDay else {
                throw RecurringTransactionError.dateBeforeAccountStart(destination.name)
            }

        case .expense, .income:
            guard let category = rule.category else {
                throw RecurringTransactionError.missingCategory
            }
            guard !category.isArchived else {
                throw RecurringTransactionError.archivedCategory(category.name)
            }

            let expectedType: CategoryType = rule.type == .income ? .income : .expense
            guard category.type == expectedType else {
                throw RecurringTransactionError.categoryTypeMismatch
            }
        }
    }

    private static func dateByAddingMonths(
        _ months: Int,
        to date: Date,
        anchorDate: Date,
        calendar: Calendar
    ) -> Date {
        let currentComponents = calendar.dateComponents([.year, .month], from: date)
        guard let currentYear = currentComponents.year,
              let currentMonth = currentComponents.month,
              let currentMonthStart = calendar.date(
                from: DateComponents(year: currentYear, month: currentMonth, day: 1)
              ),
              let targetMonthStart = calendar.date(
                byAdding: .month,
                value: months,
                to: currentMonthStart
              ) else {
            return calendar.startOfDay(for: date)
        }

        let anchorDay = calendar.component(.day, from: anchorDate)
        let maxDay = calendar.range(of: .day, in: .month, for: targetMonthStart)?.count ?? 28
        let targetComponents = calendar.dateComponents([.year, .month], from: targetMonthStart)

        let result = calendar.date(
            from: DateComponents(
                year: targetComponents.year,
                month: targetComponents.month,
                day: min(anchorDay, maxDay)
            )
        ) ?? targetMonthStart

        return calendar.startOfDay(for: result)
    }

    private static func dateByAddingYear(
        to date: Date,
        anchorDate: Date,
        calendar: Calendar
    ) -> Date {
        let currentYear = calendar.component(.year, from: date)
        let targetYear = currentYear + 1
        let anchorMonth = calendar.component(.month, from: anchorDate)
        let anchorDay = calendar.component(.day, from: anchorDate)

        guard let targetMonthStart = calendar.date(
            from: DateComponents(year: targetYear, month: anchorMonth, day: 1)
        ) else {
            return calendar.startOfDay(for: date)
        }

        let maxDay = calendar.range(of: .day, in: .month, for: targetMonthStart)?.count ?? 28
        let result = calendar.date(
            from: DateComponents(
                year: targetYear,
                month: anchorMonth,
                day: min(anchorDay, maxDay)
            )
        ) ?? targetMonthStart

        return calendar.startOfDay(for: result)
    }

    private static func startOfDay(_ date: Date, calendar: Calendar) -> Date {
        calendar.startOfDay(for: date)
    }
}

enum RecurringTransactionError: LocalizedError {
    case inactiveRule
    case notDueYet
    case invalidAmount
    case missingAccount
    case archivedAccount(String)
    case missingTransferAccount
    case sameTransferAccount
    case missingCategory
    case archivedCategory(String)
    case categoryTypeMismatch
    case dateBeforeAccountStart(String)
    case persistenceFailed(String)

    var errorDescription: String? {
        switch self {
        case .inactiveRule:
            "Ponavljajoča transakcija je trenutno zaustavljena."
        case .notDueYet:
            "Ta transakcija še ni zapadla."
        case .invalidAmount:
            "Znesek mora biti večji od 0."
        case .missingAccount:
            "Ponavljajoča transakcija nima veljavnega računa."
        case .archivedAccount(let name):
            "Račun \"\(name)\" je arhiviran. Pred potrditvijo izberi aktiven račun."
        case .missingTransferAccount:
            "Za prenos izberi ciljni račun."
        case .sameTransferAccount:
            "Izvorni in ciljni račun ne smeta biti ista."
        case .missingCategory:
            "Izberi kategorijo."
        case .archivedCategory(let name):
            "Kategorija \"\(name)\" je arhivirana. Pred potrditvijo izberi aktivno kategorijo."
        case .categoryTypeMismatch:
            "Izbrana kategorija ne ustreza vrsti transakcije."
        case .dateBeforeAccountStart(let name):
            "Datum ne more biti pred začetkom računa \"\(name)\"."
        case .persistenceFailed(let message):
            "Spremembe ni bilo mogoče shraniti: \(message)"
        }
    }
}
