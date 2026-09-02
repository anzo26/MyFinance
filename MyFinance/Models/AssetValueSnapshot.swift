import Foundation
import SwiftData

enum ManualWealthSnapshotSource: String, Codable, CaseIterable {
    case baseline
    case manual
    case archived
    case reactivated

    var title: String {
        switch self {
        case .baseline: return "Začetna vrednost"
        case .manual: return "Ročna cenitev"
        case .archived: return "Arhivirano"
        case .reactivated: return "Ponovno aktivirano"
        }
    }

    var systemImage: String {
        switch self {
        case .baseline: return "flag"
        case .manual: return "pencil.and.list.clipboard"
        case .archived: return "archivebox"
        case .reactivated: return "arrow.uturn.backward"
        }
    }
}

/// Dated valuation of a manually maintained asset.
///
/// The relationship intentionally lives only on the snapshot side so adding
/// history remains an additive SwiftData change while V2 is still in development.
@Model
final class AssetValueSnapshot: Identifiable {
    @Attribute(.unique) var id: UUID
    var value: Decimal
    var date: Date
    var sourceRawValue: String
    var note: String
    var asset: Asset?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        value: Decimal,
        date: Date = .now,
        source: ManualWealthSnapshotSource = .manual,
        note: String = "",
        asset: Asset? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.value = value.magnitude
        self.date = date
        self.sourceRawValue = source.rawValue
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.asset = asset
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var source: ManualWealthSnapshotSource {
        get { ManualWealthSnapshotSource(rawValue: sourceRawValue) ?? .manual }
        set { sourceRawValue = newValue.rawValue }
    }
}
