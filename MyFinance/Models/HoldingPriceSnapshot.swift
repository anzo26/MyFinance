import Foundation
import SwiftData

enum HoldingPriceSnapshotSource: String, Codable, CaseIterable, Identifiable {
    case baseline
    case manual

    var id: String { rawValue }

    var title: String {
        switch self {
        case .baseline: return "Začetna cena"
        case .manual: return "Ročna cena"
        }
    }

    var systemImage: String {
        switch self {
        case .baseline: return "flag.checkered"
        case .manual: return "pencil"
        }
    }
}

/// A dated manual valuation for one investment unit.
///
/// The current price remains denormalized on `Holding` for fast current views,
/// while this audit trail provides the source of truth for historical charts.
/// Trade execution prices are intentionally not duplicated here; historical
/// valuation can use them as a fallback when no explicit price exists yet.
@Model
final class HoldingPriceSnapshot: Identifiable {
    @Attribute(.unique) var id: UUID
    var price: Decimal
    var date: Date
    var sourceRawValue: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify) var holding: Holding?

    init(
        id: UUID = UUID(),
        price: Decimal,
        date: Date,
        source: HoldingPriceSnapshotSource = .manual,
        holding: Holding? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.price = price.magnitude
        self.date = date
        self.sourceRawValue = source.rawValue
        self.holding = holding
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var source: HoldingPriceSnapshotSource {
        get { HoldingPriceSnapshotSource(rawValue: sourceRawValue) ?? .manual }
        set { sourceRawValue = newValue.rawValue }
    }
}
