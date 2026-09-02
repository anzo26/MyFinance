import Foundation
import SwiftData

enum ManualWealthHistoryError: LocalizedError, Equatable {
    case invalidValue
    case futureDate
    case duplicateDate
    case missingAsset
    case missingLiability
    case systemSnapshotReadOnly
    case lastValuationCannotBeDeleted

    var errorDescription: String? {
        switch self {
        case .invalidValue:
            return "Vrednost mora biti 0 ali več."
        case .futureDate:
            return "Vrednotenja ni mogoče shraniti za prihodnji datum."
        case .duplicateDate:
            return "Za ta datum že obstaja ročna vrednost. Uredi obstoječi vnos."
        case .missingAsset:
            return "Cenitev ni povezana s premoženjem."
        case .missingLiability:
            return "Stanje ni povezano z obveznostjo."
        case .systemSnapshotReadOnly:
            return "Sistemskega dogodka ni mogoče ročno urejati ali izbrisati."
        case .lastValuationCannotBeDeleted:
            return "Zadnje vrednotenjske točke ni mogoče izbrisati."
        }
    }
}

@MainActor
enum ManualWealthHistoryService {
    static func bootstrapIfNeeded(
        context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        do {
            let assets = try context.fetch(FetchDescriptor<Asset>())
            let liabilities = try context.fetch(FetchDescriptor<Liability>())
            let assetSnapshots = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
            let liabilitySnapshots = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())

            let assetIDsWithHistory = Set(assetSnapshots.compactMap { $0.asset?.id })
            let liabilityIDsWithHistory = Set(liabilitySnapshots.compactMap { $0.liability?.id })
            var inserted = false

            for asset in assets where !assetIDsWithHistory.contains(asset.id) {
                let baselineDate = min(asset.valuationDate, now)
                context.insert(
                    AssetValueSnapshot(
                        value: asset.currentValue,
                        date: calendar.startOfDay(for: baselineDate),
                        source: .baseline,
                        asset: asset,
                        createdAt: asset.createdAt,
                        updatedAt: asset.updatedAt
                    )
                )
                inserted = true

                if asset.isArchived {
                    context.insert(
                        AssetValueSnapshot(
                            value: 0,
                            date: max(asset.updatedAt, calendar.startOfDay(for: baselineDate)),
                            source: .archived,
                            asset: asset
                        )
                    )
                }
            }

            for liability in liabilities where !liabilityIDsWithHistory.contains(liability.id) {
                let baselineDate = min(liability.balanceDate, now)
                context.insert(
                    LiabilityBalanceSnapshot(
                        balance: liability.currentBalance,
                        date: calendar.startOfDay(for: baselineDate),
                        source: .baseline,
                        liability: liability,
                        createdAt: liability.createdAt,
                        updatedAt: liability.updatedAt
                    )
                )
                inserted = true

                if liability.isArchived {
                    context.insert(
                        LiabilityBalanceSnapshot(
                            balance: 0,
                            date: max(liability.updatedAt, calendar.startOfDay(for: baselineDate)),
                            source: .archived,
                            liability: liability
                        )
                    )
                }
            }

            if inserted {
                try context.save()
            }
        } catch {
            assertionFailure("Zgodovine premoženja in obveznosti ni bilo mogoče inicializirati: \(error)")
        }
    }

    @discardableResult
    static func upsertAssetValue(
        for asset: Asset,
        value: Decimal,
        date: Date,
        note: String = "",
        editing snapshot: AssetValueSnapshot? = nil,
        context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws -> AssetValueSnapshot {
        guard value >= 0 else { throw ManualWealthHistoryError.invalidValue }
        guard date <= now else { throw ManualWealthHistoryError.futureDate }
        if let snapshot, snapshot.source == .archived || snapshot.source == .reactivated {
            throw ManualWealthHistoryError.systemSnapshotReadOnly
        }

        let normalizedDate = calendar.startOfDay(for: date)
        let all = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
        let relevant = all.filter { $0.asset?.id == asset.id }
        let sameDay = relevant.first {
            $0.id != snapshot?.id
                && ($0.source == .manual || $0.source == .baseline)
                && calendar.isDate($0.date, inSameDayAs: normalizedDate)
        }

        let target: AssetValueSnapshot
        if let snapshot {
            guard snapshot.asset?.id == asset.id else { throw ManualWealthHistoryError.missingAsset }
            guard sameDay == nil else { throw ManualWealthHistoryError.duplicateDate }
            target = snapshot
        } else if let sameDay {
            target = sameDay
        } else {
            target = AssetValueSnapshot(value: value, date: normalizedDate, source: .manual, asset: asset)
            context.insert(target)
        }

        target.value = value.magnitude
        target.date = normalizedDate
        target.source = .manual
        target.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        target.asset = asset
        target.updatedAt = now

        var updated = relevant.filter { $0.id != target.id }
        updated.append(target)
        synchronizeCurrentValue(for: asset, snapshots: updated, now: now)
        return target
    }

    @discardableResult
    static func upsertLiabilityBalance(
        for liability: Liability,
        balance: Decimal,
        date: Date,
        note: String = "",
        editing snapshot: LiabilityBalanceSnapshot? = nil,
        context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws -> LiabilityBalanceSnapshot {
        guard balance >= 0 else { throw ManualWealthHistoryError.invalidValue }
        guard date <= now else { throw ManualWealthHistoryError.futureDate }
        if let snapshot, snapshot.source == .archived || snapshot.source == .reactivated {
            throw ManualWealthHistoryError.systemSnapshotReadOnly
        }

        let normalizedDate = calendar.startOfDay(for: date)
        let all = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        let relevant = all.filter { $0.liability?.id == liability.id }
        let sameDay = relevant.first {
            $0.id != snapshot?.id
                && ($0.source == .manual || $0.source == .baseline)
                && calendar.isDate($0.date, inSameDayAs: normalizedDate)
        }

        let target: LiabilityBalanceSnapshot
        if let snapshot {
            guard snapshot.liability?.id == liability.id else { throw ManualWealthHistoryError.missingLiability }
            guard sameDay == nil else { throw ManualWealthHistoryError.duplicateDate }
            target = snapshot
        } else if let sameDay {
            target = sameDay
        } else {
            target = LiabilityBalanceSnapshot(balance: balance, date: normalizedDate, source: .manual, liability: liability)
            context.insert(target)
        }

        target.balance = balance.magnitude
        target.date = normalizedDate
        target.source = .manual
        target.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        target.liability = liability
        target.updatedAt = now

        var updated = relevant.filter { $0.id != target.id }
        updated.append(target)
        synchronizeCurrentBalance(for: liability, snapshots: updated, now: now)
        return target
    }

    static func recordArchiveState(
        archived: Bool,
        for asset: Asset,
        context: ModelContext,
        now: Date = .now
    ) throws {
        context.insert(
            AssetValueSnapshot(
                value: archived ? 0 : asset.currentValue,
                date: now,
                source: archived ? .archived : .reactivated,
                asset: asset
            )
        )
        asset.isArchived = archived
        asset.updatedAt = now
    }

    static func recordArchiveState(
        archived: Bool,
        for liability: Liability,
        context: ModelContext,
        now: Date = .now
    ) throws {
        context.insert(
            LiabilityBalanceSnapshot(
                balance: archived ? 0 : liability.currentBalance,
                date: now,
                source: archived ? .archived : .reactivated,
                liability: liability
            )
        )
        liability.isArchived = archived
        liability.updatedAt = now
    }

    static func delete(
        _ snapshot: AssetValueSnapshot,
        context: ModelContext,
        now: Date = .now
    ) throws {
        guard snapshot.source == .manual else { throw ManualWealthHistoryError.systemSnapshotReadOnly }
        guard let asset = snapshot.asset else { throw ManualWealthHistoryError.missingAsset }
        let all = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
        let remaining = all.filter { $0.asset?.id == asset.id && $0.id != snapshot.id }
        guard remaining.contains(where: { $0.source != .archived }) else {
            throw ManualWealthHistoryError.lastValuationCannotBeDeleted
        }
        context.delete(snapshot)
        synchronizeCurrentValue(for: asset, snapshots: remaining, now: now)
    }

    static func delete(
        _ snapshot: LiabilityBalanceSnapshot,
        context: ModelContext,
        now: Date = .now
    ) throws {
        guard snapshot.source == .manual else { throw ManualWealthHistoryError.systemSnapshotReadOnly }
        guard let liability = snapshot.liability else { throw ManualWealthHistoryError.missingLiability }
        let all = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        let remaining = all.filter { $0.liability?.id == liability.id && $0.id != snapshot.id }
        guard remaining.contains(where: { $0.source != .archived }) else {
            throw ManualWealthHistoryError.lastValuationCannotBeDeleted
        }
        context.delete(snapshot)
        synchronizeCurrentBalance(for: liability, snapshots: remaining, now: now)
    }

    nonisolated static func assetSnapshots(
        for asset: Asset,
        from snapshots: [AssetValueSnapshot]
    ) -> [AssetValueSnapshot] {
        snapshots
            .filter { $0.asset?.id == asset.id }
            .sorted(by: newestAssetFirst)
    }

    nonisolated static func liabilitySnapshots(
        for liability: Liability,
        from snapshots: [LiabilityBalanceSnapshot]
    ) -> [LiabilityBalanceSnapshot] {
        snapshots
            .filter { $0.liability?.id == liability.id }
            .sorted(by: newestLiabilityFirst)
    }

    nonisolated static func assetValue(
        for asset: Asset,
        snapshots: [AssetValueSnapshot],
        asOf date: Date
    ) -> Decimal? {
        snapshots
            .filter { $0.asset?.id == asset.id && $0.date <= date }
            .max(by: assetChronologicalSort)?
            .value
    }

    nonisolated static func liabilityBalance(
        for liability: Liability,
        snapshots: [LiabilityBalanceSnapshot],
        asOf date: Date
    ) -> Decimal? {
        snapshots
            .filter { $0.liability?.id == liability.id && $0.date <= date }
            .max(by: liabilityChronologicalSort)?
            .balance
    }

    private static func synchronizeCurrentValue(
        for asset: Asset,
        snapshots: [AssetValueSnapshot],
        now: Date
    ) {
        guard let latest = snapshots
            .filter({ $0.source != .archived && $0.date <= now })
            .max(by: assetChronologicalSort) else { return }
        asset.currentValue = latest.value
        asset.valuationDate = latest.date
        asset.updatedAt = now
    }

    private static func synchronizeCurrentBalance(
        for liability: Liability,
        snapshots: [LiabilityBalanceSnapshot],
        now: Date
    ) {
        guard let latest = snapshots
            .filter({ $0.source != .archived && $0.date <= now })
            .max(by: liabilityChronologicalSort) else { return }
        liability.currentBalance = latest.balance
        liability.balanceDate = latest.date
        liability.updatedAt = now
    }

    nonisolated private static func assetChronologicalSort(_ lhs: AssetValueSnapshot, _ rhs: AssetValueSnapshot) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    nonisolated private static func liabilityChronologicalSort(_ lhs: LiabilityBalanceSnapshot, _ rhs: LiabilityBalanceSnapshot) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    nonisolated private static func newestAssetFirst(_ lhs: AssetValueSnapshot, _ rhs: AssetValueSnapshot) -> Bool {
        if lhs.date != rhs.date { return lhs.date > rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt > rhs.updatedAt }
        return lhs.id.uuidString > rhs.id.uuidString
    }

    nonisolated private static func newestLiabilityFirst(_ lhs: LiabilityBalanceSnapshot, _ rhs: LiabilityBalanceSnapshot) -> Bool {
        if lhs.date != rhs.date { return lhs.date > rhs.date }
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt > rhs.updatedAt }
        return lhs.id.uuidString > rhs.id.uuidString
    }
}
