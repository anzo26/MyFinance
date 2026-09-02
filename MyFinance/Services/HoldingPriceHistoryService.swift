import Foundation
import SwiftData

enum HoldingPriceHistoryError: LocalizedError, Equatable {
    case invalidPrice
    case futureDate
    case duplicateDate
    case missingHolding
    case lastSnapshotCannotBeDeleted

    var errorDescription: String? {
        switch self {
        case .invalidPrice:
            return "Vnesi veljavno ceno, večjo od 0."
        case .futureDate:
            return "Cena ne more biti shranjena za prihodnji datum."
        case .duplicateDate:
            return "Za ta datum že obstaja cenitev. Uredi obstoječo ceno."
        case .missingHolding:
            return "Cenitev ni povezana z investicijsko pozicijo."
        case .lastSnapshotCannotBeDeleted:
            return "Zadnje cenitve ni mogoče izbrisati, ker pozicija potrebuje trenutno ceno."
        }
    }
}

@MainActor
enum HoldingPriceHistoryService {
    /// Backfills one baseline price for holdings created before price history existed.
    /// The operation is idempotent and intentionally does not synthesize older prices.
    static func bootstrapIfNeeded(
        context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        do {
            let holdings = try context.fetch(FetchDescriptor<Holding>())
            let snapshots = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
            let holdingIDsWithSnapshots = Set(snapshots.compactMap { $0.holding?.id })
            var inserted = false

            for holding in holdings where !holdingIDsWithSnapshots.contains(holding.id) {
                guard holding.currentPrice > 0 else { continue }
                let date = min(holding.priceUpdatedAt, now)
                context.insert(
                    HoldingPriceSnapshot(
                        price: holding.currentPrice,
                        date: date,
                        source: .baseline,
                        holding: holding
                    )
                )
                inserted = true
            }

            if inserted {
                try context.save()
            }
        } catch {
            assertionFailure("Zgodovine cen ni bilo mogoče inicializirati: \(error)")
        }
    }

    /// Creates or updates a dated price. Adding another price for the same day
    /// updates that day's existing record instead of creating a duplicate.
    @discardableResult
    static func upsertPrice(
        for holding: Holding,
        price: Decimal,
        date: Date,
        source: HoldingPriceSnapshotSource = .manual,
        editing snapshot: HoldingPriceSnapshot? = nil,
        context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws -> HoldingPriceSnapshot {
        guard price > 0 else { throw HoldingPriceHistoryError.invalidPrice }
        guard date <= now else { throw HoldingPriceHistoryError.futureDate }

        let normalizedDate = calendar.startOfDay(for: date)
        let allSnapshots = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        let holdingSnapshots = allSnapshots.filter { $0.holding?.id == holding.id }
        let sameDay = holdingSnapshots.first {
            calendar.isDate($0.date, inSameDayAs: normalizedDate) && $0.id != snapshot?.id
        }

        let target: HoldingPriceSnapshot
        if let snapshot {
            guard snapshot.holding?.id == holding.id else {
                throw HoldingPriceHistoryError.missingHolding
            }
            guard sameDay == nil else { throw HoldingPriceHistoryError.duplicateDate }
            target = snapshot
        } else if let sameDay {
            target = sameDay
        } else {
            target = HoldingPriceSnapshot(
                price: price,
                date: normalizedDate,
                source: source,
                holding: holding
            )
            context.insert(target)
        }

        target.price = price.magnitude
        target.date = normalizedDate
        target.source = source
        target.holding = holding
        target.updatedAt = now

        var updatedSnapshots = holdingSnapshots.filter { $0.id != target.id }
        updatedSnapshots.append(target)
        synchronizeCurrentPrice(
            for: holding,
            snapshots: updatedSnapshots,
            now: now
        )
        return target
    }

    static func delete(
        _ snapshot: HoldingPriceSnapshot,
        context: ModelContext,
        now: Date = .now
    ) throws {
        guard let holding = snapshot.holding else {
            throw HoldingPriceHistoryError.missingHolding
        }

        let allSnapshots = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        let remaining = allSnapshots.filter {
            $0.holding?.id == holding.id && $0.id != snapshot.id
        }
        guard !remaining.isEmpty else {
            throw HoldingPriceHistoryError.lastSnapshotCannotBeDeleted
        }

        context.delete(snapshot)
        synchronizeCurrentPrice(for: holding, snapshots: remaining, now: now)
    }

    static func synchronizeCurrentPrice(
        for holding: Holding,
        snapshots: [HoldingPriceSnapshot],
        now: Date = .now
    ) {
        guard let latest = snapshots
            .filter({ $0.price > 0 && $0.date <= now })
            .max(by: snapshotSort) else {
            return
        }

        holding.currentPrice = latest.price
        holding.priceUpdatedAt = latest.date
        holding.updatedAt = now
    }

    static func snapshots(
        for holding: Holding,
        from snapshots: [HoldingPriceSnapshot]
    ) -> [HoldingPriceSnapshot] {
        snapshots
            .filter { $0.holding?.id == holding.id }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date > rhs.date }
                if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt > rhs.updatedAt }
                return lhs.id.uuidString > rhs.id.uuidString
            }
    }

    private static func snapshotSort(
        _ lhs: HoldingPriceSnapshot,
        _ rhs: HoldingPriceSnapshot
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
