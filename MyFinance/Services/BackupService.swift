import CryptoKit
import Foundation
import Security
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct BackupAccount: Codable {
    let id: UUID
    let name: String
    let typeRawValue: String
    let currencyCode: String
    let openingBalance: Decimal
    let createdAt: Date
    let sortOrder: Int
    let isArchived: Bool
}

struct BackupCategory: Codable {
    let id: UUID
    let name: String
    let icon: String
    let typeRawValue: String
    let sortOrder: Int
    let isArchived: Bool
    let colorKey: String?
}

struct BackupTransaction: Codable {
    let id: UUID
    let typeRawValue: String
    let amount: Decimal
    let date: Date
    let note: String
    let accountID: UUID?
    let transferAccountID: UUID?
    let categoryID: UUID?
    let createdAt: Date
    let updatedAt: Date
}

struct BackupSnapshot: Codable {
    let id: UUID
    let accountID: UUID?
    let date: Date
    let balance: Decimal
}

struct BackupRecurringTransaction: Codable {
    let id: UUID
    let typeRawValue: String
    let amount: Decimal
    let note: String
    let frequencyRawValue: String
    let anchorDate: Date
    let nextDueDate: Date
    let lastGeneratedDate: Date?
    let isActive: Bool
    let accountID: UUID?
    let transferAccountID: UUID?
    let categoryID: UUID?
    let createdAt: Date
    let updatedAt: Date
}

struct BackupFinancialGoal: Codable {
    let id: UUID
    let name: String
    let icon: String
    let colorRawValue: String
    let targetAmount: Decimal
    let manualCurrentAmount: Decimal
    let currencyCode: String
    let trackingModeRawValue: String
    let targetDate: Date?
    let sortOrder: Int
    let isArchived: Bool
    let linkedAccountID: UUID?
    let createdAt: Date
    let updatedAt: Date
}

struct BackupAsset: Codable {
    let id: UUID
    let name: String
    let typeRawValue: String
    let currentValue: Decimal
    let purchaseValue: Decimal?
    let purchaseDate: Date?
    let valuationDate: Date
    let currencyCode: String
    let note: String
    let isIncludedInNetWorth: Bool
    let sortOrder: Int
    let isArchived: Bool
    let createdAt: Date
    let updatedAt: Date
}

struct BackupLiability: Codable {
    let id: UUID
    let name: String
    let typeRawValue: String
    let currentBalance: Decimal
    let originalAmount: Decimal?
    let interestRate: Decimal?
    let monthlyPayment: Decimal?
    let startDate: Date?
    let maturityDate: Date?
    let balanceDate: Date
    let currencyCode: String
    let note: String
    let isIncludedInNetWorth: Bool
    let sortOrder: Int
    let isArchived: Bool
    let createdAt: Date
    let updatedAt: Date
}

struct BackupHolding: Codable {
    let id: UUID
    let name: String
    let symbol: String
    let typeRawValue: String
    let currentPrice: Decimal
    let priceUpdatedAt: Date
    let currencyCode: String
    let accountID: UUID?
    let note: String
    let isIncludedInNetWorth: Bool
    let sortOrder: Int
    let isArchived: Bool
    let createdAt: Date
    let updatedAt: Date
}

struct BackupInvestmentTransaction: Codable {
    let id: UUID
    let typeRawValue: String
    let quantity: Decimal
    let pricePerUnit: Decimal
    let fee: Decimal
    let date: Date
    let note: String
    let holdingID: UUID
    // Optional for decoding V6 backups. V7 always writes both fields.
    let settlementModeRawValue: String?
    let accountID: UUID?
    let createdAt: Date
    let updatedAt: Date

    init(
        id: UUID,
        typeRawValue: String,
        quantity: Decimal,
        pricePerUnit: Decimal,
        fee: Decimal,
        date: Date,
        note: String,
        holdingID: UUID,
        settlementModeRawValue: String? = nil,
        accountID: UUID? = nil,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.typeRawValue = typeRawValue
        self.quantity = quantity
        self.pricePerUnit = pricePerUnit
        self.fee = fee
        self.date = date
        self.note = note
        self.holdingID = holdingID
        self.settlementModeRawValue = settlementModeRawValue
        self.accountID = accountID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

struct BackupHoldingPriceSnapshot: Codable {
    let id: UUID
    let price: Decimal
    let date: Date
    let sourceRawValue: String
    let holdingID: UUID
    let createdAt: Date
    let updatedAt: Date
}


struct BackupAssetValueSnapshot: Codable {
    let id: UUID
    let value: Decimal
    let date: Date
    let sourceRawValue: String
    let note: String
    let assetID: UUID
    let createdAt: Date
    let updatedAt: Date
}

struct BackupLiabilityBalanceSnapshot: Codable {
    let id: UUID
    let balance: Decimal
    let date: Date
    let sourceRawValue: String
    let note: String
    let liabilityID: UUID
    let createdAt: Date
    let updatedAt: Date
}

struct BackupSettings: Codable, Equatable {
    let baseCurrency: String
    let defaultTransactionAccountID: UUID?
}

struct BackupPayload: Codable {
    let version: Int
    let exportedAt: Date
    let accounts: [BackupAccount]
    let categories: [BackupCategory]
    let transactions: [BackupTransaction]
    let snapshots: [BackupSnapshot]
    // Optional collections keep older backup payloads restorable as new V1.5 models are added.
    let recurringTransactions: [BackupRecurringTransaction]?
    let goals: [BackupFinancialGoal]?
    // Optional so V1-V4 backups remain decodable. V5+ exports contain both arrays.
    let assets: [BackupAsset]?
    let liabilities: [BackupLiability]?
    // Optional so V1-V5 backups remain decodable. V6 exports always contain both arrays.
    let holdings: [BackupHolding]?
    let investmentTransactions: [BackupInvestmentTransaction]?
    // Optional so V1-V7 backups remain decodable. V8 exports investment price history.
    let holdingPriceSnapshots: [BackupHoldingPriceSnapshot]?
    // Optional so V1-V8 backups remain decodable. V9 exports manual wealth history.
    let assetValueSnapshots: [BackupAssetValueSnapshot]?
    let liabilityBalanceSnapshots: [BackupLiabilityBalanceSnapshot]?
    let settings: BackupSettings?

    init(
        version: Int,
        exportedAt: Date,
        accounts: [BackupAccount],
        categories: [BackupCategory],
        transactions: [BackupTransaction],
        snapshots: [BackupSnapshot],
        recurringTransactions: [BackupRecurringTransaction]? = nil,
        goals: [BackupFinancialGoal]? = nil,
        assets: [BackupAsset]? = nil,
        liabilities: [BackupLiability]? = nil,
        holdings: [BackupHolding]? = nil,
        investmentTransactions: [BackupInvestmentTransaction]? = nil,
        holdingPriceSnapshots: [BackupHoldingPriceSnapshot]? = nil,
        assetValueSnapshots: [BackupAssetValueSnapshot]? = nil,
        liabilityBalanceSnapshots: [BackupLiabilityBalanceSnapshot]? = nil,
        settings: BackupSettings? = nil
    ) {
        self.version = version
        self.exportedAt = exportedAt
        self.accounts = accounts
        self.categories = categories
        self.transactions = transactions
        self.snapshots = snapshots
        self.recurringTransactions = recurringTransactions
        self.goals = goals
        self.assets = assets
        self.liabilities = liabilities
        self.holdings = holdings
        self.investmentTransactions = investmentTransactions
        self.holdingPriceSnapshots = holdingPriceSnapshots
        self.assetValueSnapshots = assetValueSnapshots
        self.liabilityBalanceSnapshots = liabilityBalanceSnapshots
        self.settings = settings
    }

    private enum CodingKeys: String, CodingKey {
        case version
        case exportedAt
        case accounts
        case categories
        case transactions
        case snapshots
        case recurringTransactions
        case goals
        case assets
        case liabilities
        case holdings
        case investmentTransactions
        case holdingPriceSnapshots
        case assetValueSnapshots
        case liabilityBalanceSnapshots
        case settings
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        exportedAt = try container.decode(Date.self, forKey: .exportedAt)
        accounts = try container.decode([BackupAccount].self, forKey: .accounts)
        categories = try container.decode([BackupCategory].self, forKey: .categories)
        transactions = try container.decode([BackupTransaction].self, forKey: .transactions)
        snapshots = try container.decode([BackupSnapshot].self, forKey: .snapshots)
        recurringTransactions = try container.decodeIfPresent(
            [BackupRecurringTransaction].self,
            forKey: .recurringTransactions
        )
        goals = try container.decodeIfPresent(
            [BackupFinancialGoal].self,
            forKey: .goals
        )
        assets = try container.decodeIfPresent(
            [BackupAsset].self,
            forKey: .assets
        )
        liabilities = try container.decodeIfPresent(
            [BackupLiability].self,
            forKey: .liabilities
        )
        holdings = try container.decodeIfPresent(
            [BackupHolding].self,
            forKey: .holdings
        )
        investmentTransactions = try container.decodeIfPresent(
            [BackupInvestmentTransaction].self,
            forKey: .investmentTransactions
        )
        holdingPriceSnapshots = try container.decodeIfPresent(
            [BackupHoldingPriceSnapshot].self,
            forKey: .holdingPriceSnapshots
        )
        assetValueSnapshots = try container.decodeIfPresent(
            [BackupAssetValueSnapshot].self,
            forKey: .assetValueSnapshots
        )
        liabilityBalanceSnapshots = try container.decodeIfPresent(
            [BackupLiabilityBalanceSnapshot].self,
            forKey: .liabilityBalanceSnapshots
        )
        settings = try container.decodeIfPresent(
            BackupSettings.self,
            forKey: .settings
        )
    }
}

private struct EncryptedBackupEnvelope: Codable {
    let format: String
    let version: Int
    let cipher: String
    let kdf: String
    let iterations: Int
    let salt: Data
    let sealedPayload: Data
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum BackupService {
    static let minimumBackupPasswordLength = 12

    private static let payloadVersion = 9
    private static let minimumSupportedPayloadVersion = 1
    private static let envelopeFormat = "com.myfinance.encrypted-backup"
    private static let envelopeVersion = 1
    private static let cipherName = "AES-256-GCM"
    private static let kdfName = "PBKDF2-HMAC-SHA256"
    private static let pbkdf2Iterations = 210_000
    private static let saltByteCount = 16
    private static let keyByteCount = 32

    @MainActor
    static func makePayloadData(
        accounts: [Account],
        categories: [Category],
        transactions: [FinanceTransaction],
        snapshots: [BalanceSnapshot],
        recurringTransactions: [RecurringTransaction] = [],
        goals: [FinancialGoal] = [],
        assets: [Asset] = [],
        liabilities: [Liability] = [],
        holdings: [Holding] = [],
        investmentTransactions: [InvestmentTransaction] = [],
        holdingPriceSnapshots: [HoldingPriceSnapshot] = [],
        assetValueSnapshots: [AssetValueSnapshot] = [],
        liabilityBalanceSnapshots: [LiabilityBalanceSnapshot] = [],
        baseCurrency: String? = nil,
        defaultTransactionAccountID: UUID? = nil
    ) throws -> Data {
        let normalizedBaseCurrency = normalizedCurrencyCode(
            baseCurrency
                ?? accounts.first?.currencyCode
                ?? goals.first?.currencyCode
                ?? assets.first?.currencyCode
                ?? liabilities.first?.currencyCode
                ?? holdings.first?.currencyCode
                ?? "EUR"
        )

        var backupPriceSnapshots = try holdingPriceSnapshots.map { snapshot -> BackupHoldingPriceSnapshot in
            guard let holdingID = snapshot.holding?.id else {
                throw BackupError.invalidPayload("Cenitev investicije ni povezana s pozicijo.")
            }
            return BackupHoldingPriceSnapshot(
                id: snapshot.id,
                price: snapshot.price,
                date: snapshot.date,
                sourceRawValue: snapshot.source.rawValue,
                holdingID: holdingID,
                createdAt: snapshot.createdAt,
                updatedAt: snapshot.updatedAt
            )
        }
        let holdingsWithPriceHistory = Set(backupPriceSnapshots.map(\.holdingID))
        for holding in holdings where !holdingsWithPriceHistory.contains(holding.id) {
            backupPriceSnapshots.append(
                BackupHoldingPriceSnapshot(
                    id: UUID(),
                    price: holding.currentPrice,
                    date: holding.priceUpdatedAt,
                    sourceRawValue: HoldingPriceSnapshotSource.baseline.rawValue,
                    holdingID: holding.id,
                    createdAt: holding.createdAt,
                    updatedAt: holding.updatedAt
                )
            )
        }

        var backupAssetValueSnapshots = try assetValueSnapshots.map { snapshot -> BackupAssetValueSnapshot in
            guard let assetID = snapshot.asset?.id else {
                throw BackupError.invalidPayload("Cenitev premoženja ni povezana s postavko.")
            }
            return BackupAssetValueSnapshot(
                id: snapshot.id,
                value: snapshot.value,
                date: snapshot.date,
                sourceRawValue: snapshot.source.rawValue,
                note: snapshot.note,
                assetID: assetID,
                createdAt: snapshot.createdAt,
                updatedAt: snapshot.updatedAt
            )
        }
        let assetsWithHistory = Set(backupAssetValueSnapshots.map(\.assetID))
        for asset in assets where !assetsWithHistory.contains(asset.id) {
            backupAssetValueSnapshots.append(
                BackupAssetValueSnapshot(
                    id: UUID(),
                    value: asset.currentValue,
                    date: asset.valuationDate,
                    sourceRawValue: ManualWealthSnapshotSource.baseline.rawValue,
                    note: "",
                    assetID: asset.id,
                    createdAt: asset.createdAt,
                    updatedAt: asset.updatedAt
                )
            )
            if asset.isArchived {
                backupAssetValueSnapshots.append(
                    BackupAssetValueSnapshot(
                        id: UUID(),
                        value: 0,
                        date: asset.updatedAt,
                        sourceRawValue: ManualWealthSnapshotSource.archived.rawValue,
                        note: "",
                        assetID: asset.id,
                        createdAt: asset.updatedAt,
                        updatedAt: asset.updatedAt
                    )
                )
            }
        }

        var backupLiabilityBalanceSnapshots = try liabilityBalanceSnapshots.map { snapshot -> BackupLiabilityBalanceSnapshot in
            guard let liabilityID = snapshot.liability?.id else {
                throw BackupError.invalidPayload("Stanje obveznosti ni povezano s postavko.")
            }
            return BackupLiabilityBalanceSnapshot(
                id: snapshot.id,
                balance: snapshot.balance,
                date: snapshot.date,
                sourceRawValue: snapshot.source.rawValue,
                note: snapshot.note,
                liabilityID: liabilityID,
                createdAt: snapshot.createdAt,
                updatedAt: snapshot.updatedAt
            )
        }
        let liabilitiesWithHistory = Set(backupLiabilityBalanceSnapshots.map(\.liabilityID))
        for liability in liabilities where !liabilitiesWithHistory.contains(liability.id) {
            backupLiabilityBalanceSnapshots.append(
                BackupLiabilityBalanceSnapshot(
                    id: UUID(),
                    balance: liability.currentBalance,
                    date: liability.balanceDate,
                    sourceRawValue: ManualWealthSnapshotSource.baseline.rawValue,
                    note: "",
                    liabilityID: liability.id,
                    createdAt: liability.createdAt,
                    updatedAt: liability.updatedAt
                )
            )
            if liability.isArchived {
                backupLiabilityBalanceSnapshots.append(
                    BackupLiabilityBalanceSnapshot(
                        id: UUID(),
                        balance: 0,
                        date: liability.updatedAt,
                        sourceRawValue: ManualWealthSnapshotSource.archived.rawValue,
                        note: "",
                        liabilityID: liability.id,
                        createdAt: liability.updatedAt,
                        updatedAt: liability.updatedAt
                    )
                )
            }
        }

        let payload = BackupPayload(
            version: payloadVersion,
            exportedAt: .now,
            accounts: accounts.map {
                BackupAccount(
                    id: $0.id,
                    name: $0.name,
                    typeRawValue: $0.typeRawValue,
                    currencyCode: normalizedCurrencyCode($0.currencyCode),
                    openingBalance: $0.openingBalance,
                    createdAt: $0.createdAt,
                    sortOrder: $0.sortOrder,
                    isArchived: $0.isArchived
                )
            },
            categories: categories.map {
                BackupCategory(
                    id: $0.id,
                    name: $0.name,
                    icon: $0.icon,
                    typeRawValue: $0.typeRawValue,
                    sortOrder: $0.sortOrder,
                    isArchived: $0.isArchived,
                    colorKey: $0.categoryColor.rawValue
                )
            },
            transactions: transactions.map {
                BackupTransaction(
                    id: $0.id,
                    typeRawValue: $0.typeRawValue,
                    amount: $0.amount,
                    date: $0.date,
                    note: $0.note,
                    accountID: $0.account?.id,
                    transferAccountID: $0.transferAccount?.id,
                    categoryID: $0.category?.id,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            snapshots: snapshots.map {
                BackupSnapshot(
                    id: $0.id,
                    accountID: $0.account?.id,
                    date: $0.date,
                    balance: $0.balance
                )
            },
            recurringTransactions: recurringTransactions.map {
                BackupRecurringTransaction(
                    id: $0.id,
                    typeRawValue: $0.typeRawValue,
                    amount: $0.amount,
                    note: $0.note,
                    frequencyRawValue: $0.frequencyRawValue,
                    anchorDate: $0.anchorDate,
                    nextDueDate: $0.nextDueDate,
                    lastGeneratedDate: $0.lastGeneratedDate,
                    isActive: $0.isActive,
                    accountID: $0.account?.id,
                    transferAccountID: $0.transferAccount?.id,
                    categoryID: $0.category?.id,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            goals: goals.map {
                BackupFinancialGoal(
                    id: $0.id,
                    name: $0.name,
                    icon: $0.icon,
                    colorRawValue: $0.colorRawValue,
                    targetAmount: $0.targetAmount,
                    manualCurrentAmount: $0.manualCurrentAmount,
                    currencyCode: normalizedCurrencyCode($0.currencyCode),
                    trackingModeRawValue: $0.trackingModeRawValue,
                    targetDate: $0.targetDate,
                    sortOrder: $0.sortOrder,
                    isArchived: $0.isArchived,
                    linkedAccountID: $0.linkedAccount?.id,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            assets: assets.map {
                BackupAsset(
                    id: $0.id,
                    name: $0.name,
                    typeRawValue: $0.typeRawValue,
                    currentValue: $0.currentValue,
                    purchaseValue: $0.purchaseValue,
                    purchaseDate: $0.purchaseDate,
                    valuationDate: $0.valuationDate,
                    currencyCode: normalizedCurrencyCode($0.currencyCode),
                    note: $0.note,
                    isIncludedInNetWorth: $0.isIncludedInNetWorth,
                    sortOrder: $0.sortOrder,
                    isArchived: $0.isArchived,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            liabilities: liabilities.map {
                BackupLiability(
                    id: $0.id,
                    name: $0.name,
                    typeRawValue: $0.typeRawValue,
                    currentBalance: $0.currentBalance,
                    originalAmount: $0.originalAmount,
                    interestRate: $0.interestRate,
                    monthlyPayment: $0.monthlyPayment,
                    startDate: $0.startDate,
                    maturityDate: $0.maturityDate,
                    balanceDate: $0.balanceDate,
                    currencyCode: normalizedCurrencyCode($0.currencyCode),
                    note: $0.note,
                    isIncludedInNetWorth: $0.isIncludedInNetWorth,
                    sortOrder: $0.sortOrder,
                    isArchived: $0.isArchived,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            holdings: holdings.map {
                BackupHolding(
                    id: $0.id,
                    name: $0.name,
                    symbol: $0.symbol,
                    typeRawValue: $0.typeRawValue,
                    currentPrice: $0.currentPrice,
                    priceUpdatedAt: $0.priceUpdatedAt,
                    currencyCode: normalizedCurrencyCode($0.currencyCode),
                    accountID: $0.account?.id,
                    note: $0.note,
                    isIncludedInNetWorth: $0.isIncludedInNetWorth,
                    sortOrder: $0.sortOrder,
                    isArchived: $0.isArchived,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            investmentTransactions: try investmentTransactions.map {
                guard let holdingID = $0.holding?.id else {
                    throw BackupError.invalidPayload("Investicijska transakcija ni povezana s pozicijo.")
                }
                return BackupInvestmentTransaction(
                    id: $0.id,
                    typeRawValue: $0.typeRawValue,
                    quantity: $0.quantity,
                    pricePerUnit: $0.pricePerUnit,
                    fee: $0.fee,
                    date: $0.date,
                    note: $0.note,
                    holdingID: holdingID,
                    settlementModeRawValue: $0.settlementMode.rawValue,
                    accountID: $0.account?.id,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            holdingPriceSnapshots: backupPriceSnapshots,
            assetValueSnapshots: backupAssetValueSnapshots,
            liabilityBalanceSnapshots: backupLiabilityBalanceSnapshots,
            settings: BackupSettings(
                baseCurrency: normalizedBaseCurrency,
                defaultTransactionAccountID: defaultTransactionAccountID
            )
        )

        // Never create an encrypted backup that this app cannot restore.
        try validate(payload: payload)
        return try encodePayload(payload)
    }

    static func encryptPayloadData(_ payloadData: Data, password: String) throws -> Data {
        guard password.count >= minimumBackupPasswordLength else {
            throw BackupError.passwordTooShort
        }

        let salt = try secureRandomData(count: saltByteCount)
        let key = try deriveKey(
            password: password,
            salt: salt,
            iterations: pbkdf2Iterations,
            keyByteCount: keyByteCount
        )

        let authenticatedMetadata = makeAuthenticatedMetadata(iterations: pbkdf2Iterations)
        let sealedBox = try AES.GCM.seal(
            payloadData,
            using: key,
            authenticating: authenticatedMetadata
        )

        guard let combined = sealedBox.combined else {
            throw BackupError.encryptionFailed
        }

        let envelope = EncryptedBackupEnvelope(
            format: envelopeFormat,
            version: envelopeVersion,
            cipher: cipherName,
            kdf: kdfName,
            iterations: pbkdf2Iterations,
            salt: salt,
            sealedPayload: combined
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(envelope)
    }

    static func decryptPayloadData(_ encryptedData: Data, password: String) throws -> Data {
        let envelope: EncryptedBackupEnvelope

        do {
            envelope = try JSONDecoder().decode(EncryptedBackupEnvelope.self, from: encryptedData)
        } catch {
            throw BackupError.invalidEncryptedBackup
        }

        guard envelope.format == envelopeFormat else {
            throw BackupError.invalidEncryptedBackup
        }
        guard envelope.version == envelopeVersion else {
            throw BackupError.unsupportedEncryptedBackupVersion
        }
        guard envelope.cipher == cipherName, envelope.kdf == kdfName else {
            throw BackupError.unsupportedEncryptionScheme
        }
        guard (100_000...1_000_000).contains(envelope.iterations) else {
            throw BackupError.invalidEncryptedBackup
        }
        guard envelope.salt.count == saltByteCount else {
            throw BackupError.invalidEncryptedBackup
        }
        guard !password.isEmpty else {
            throw BackupError.invalidPasswordOrCorruptedBackup
        }

        do {
            let key = try deriveKey(
                password: password,
                salt: envelope.salt,
                iterations: envelope.iterations,
                keyByteCount: keyByteCount
            )
            let sealedBox = try AES.GCM.SealedBox(combined: envelope.sealedPayload)
            return try AES.GCM.open(
                sealedBox,
                using: key,
                authenticating: makeAuthenticatedMetadata(iterations: envelope.iterations)
            )
        } catch let error as BackupError {
            throw error
        } catch {
            throw BackupError.invalidPasswordOrCorruptedBackup
        }
    }

    static func decodePayloadData(_ payloadData: Data) throws -> BackupPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let payload: BackupPayload
        do {
            payload = try decoder.decode(BackupPayload.self, from: payloadData)
        } catch {
            throw BackupError.invalidDecryptedPayload
        }

        guard (minimumSupportedPayloadVersion...payloadVersion).contains(payload.version) else {
            throw BackupError.unsupportedVersion
        }
        try validate(payload: payload)
        return payload
    }

    static func validate(payload: BackupPayload) throws {
        guard (minimumSupportedPayloadVersion...payloadVersion).contains(payload.version) else {
            throw BackupError.unsupportedVersion
        }

        let recurringTransactions = payload.recurringTransactions ?? []
        let goals = payload.goals ?? []
        let assets = payload.assets ?? []
        let liabilities = payload.liabilities ?? []
        let holdings = payload.holdings ?? []
        let investmentTransactions = payload.investmentTransactions ?? []
        let holdingPriceSnapshots = payload.holdingPriceSnapshots ?? []
        let assetValueSnapshots = payload.assetValueSnapshots ?? []
        let liabilityBalanceSnapshots = payload.liabilityBalanceSnapshots ?? []

        let accountIDs = Set(payload.accounts.map(\.id))
        let categoryIDs = Set(payload.categories.map(\.id))
        let transactionIDs = Set(payload.transactions.map(\.id))
        let snapshotIDs = Set(payload.snapshots.map(\.id))
        let recurringTransactionIDs = Set(recurringTransactions.map(\.id))
        let goalIDs = Set(goals.map(\.id))
        let assetIDs = Set(assets.map(\.id))
        let liabilityIDs = Set(liabilities.map(\.id))
        let holdingIDs = Set(holdings.map(\.id))
        let investmentTransactionIDs = Set(investmentTransactions.map(\.id))
        let holdingPriceSnapshotIDs = Set(holdingPriceSnapshots.map(\.id))
        let assetValueSnapshotIDs = Set(assetValueSnapshots.map(\.id))
        let liabilityBalanceSnapshotIDs = Set(liabilityBalanceSnapshots.map(\.id))

        guard accountIDs.count == payload.accounts.count,
              categoryIDs.count == payload.categories.count,
              transactionIDs.count == payload.transactions.count,
              snapshotIDs.count == payload.snapshots.count,
              recurringTransactionIDs.count == recurringTransactions.count,
              goalIDs.count == goals.count,
              assetIDs.count == assets.count,
              liabilityIDs.count == liabilities.count,
              holdingIDs.count == holdings.count,
              investmentTransactionIDs.count == investmentTransactions.count,
              holdingPriceSnapshotIDs.count == holdingPriceSnapshots.count,
              assetValueSnapshotIDs.count == assetValueSnapshots.count,
              liabilityBalanceSnapshotIDs.count == liabilityBalanceSnapshots.count else {
            throw BackupError.invalidPayload("Backup vsebuje podvojene identifikatorje.")
        }

        let accountByID = Dictionary(uniqueKeysWithValues: payload.accounts.map { ($0.id, $0) })
        let categoryByID = Dictionary(uniqueKeysWithValues: payload.categories.map { ($0.id, $0) })
        let holdingByID = Dictionary(uniqueKeysWithValues: holdings.map { ($0.id, $0) })

        if payload.version >= 4, payload.settings == nil {
            throw BackupError.invalidPayload("Backup ne vsebuje nastavitev, zahtevanih za to različico.")
        }
        if payload.version >= 5, payload.assets == nil || payload.liabilities == nil {
            throw BackupError.invalidPayload("Backup ne vsebuje premoženja in obveznosti, zahtevanih za V5.")
        }
        if payload.version >= 6, payload.holdings == nil || payload.investmentTransactions == nil {
            throw BackupError.invalidPayload("Backup ne vsebuje investicij in njihove zgodovine, zahtevanih za V6.")
        }
        if payload.version >= 8, payload.holdingPriceSnapshots == nil {
            throw BackupError.invalidPayload("Backup ne vsebuje zgodovine cen investicij, zahtevane za V8.")
        }
        if payload.version >= 9,
           payload.assetValueSnapshots == nil || payload.liabilityBalanceSnapshots == nil {
            throw BackupError.invalidPayload("Backup ne vsebuje zgodovine premoženja in obveznosti, zahtevane za V9.")
        }

        guard let baseCurrency = preferredBaseCurrency(from: payload) else {
            throw BackupError.invalidPayload("Backup ne vsebuje veljavne osnovne valute.")
        }

        if let defaultAccountID = payload.settings?.defaultTransactionAccountID {
            guard let defaultAccount = accountByID[defaultAccountID], !defaultAccount.isArchived else {
                throw BackupError.invalidPayload("Backup vsebuje neveljaven privzeti račun za hiter vnos.")
            }
        }

        for account in payload.accounts {
            guard AccountType(rawValue: account.typeRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto računa.")
            }
            guard !account.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !account.currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidPayload("Backup vsebuje račun brez veljavnega imena ali valute.")
            }
            guard normalizedCurrencyCode(account.currencyCode) == baseCurrency else {
                throw BackupError.invalidPayload("Backup vsebuje račune v različnih valutah. Ta različica aplikacije menjalnih tečajev ne podpira.")
            }
        }

        for category in payload.categories {
            guard CategoryType(rawValue: category.typeRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto kategorije.")
            }
            guard !category.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidPayload("Backup vsebuje kategorijo brez imena.")
            }
            if let colorKey = category.colorKey, CategoryColor(rawValue: colorKey) == nil {
                throw BackupError.invalidPayload("Backup vsebuje neznano barvo kategorije.")
            }
        }

        for transaction in payload.transactions {
            guard let type = TransactionType(rawValue: transaction.typeRawValue) else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto transakcije.")
            }
            guard transaction.amount > 0 else {
                throw BackupError.invalidPayload("Backup vsebuje transakcijo z neveljavnim zneskom.")
            }
            guard let accountID = transaction.accountID,
                  let account = accountByID[accountID] else {
                throw BackupError.invalidPayload("Backup vsebuje transakcijo brez veljavnega računa.")
            }
            guard isOnOrAfterAccountStart(transaction.date, account: account) else {
                throw BackupError.invalidPayload("Backup vsebuje transakcijo pred začetnim datumom računa.")
            }

            switch type {
            case .transfer:
                guard transaction.categoryID == nil,
                      let transferAccountID = transaction.transferAccountID,
                      let transferAccount = accountByID[transferAccountID],
                      transferAccountID != accountID else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljaven prenos med računi.")
                }
                guard isOnOrAfterAccountStart(transaction.date, account: transferAccount) else {
                    throw BackupError.invalidPayload("Backup vsebuje prenos pred začetnim datumom ciljnega računa.")
                }

            case .income, .expense:
                guard transaction.transferAccountID == nil else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno povezavo med transakcijo in računom.")
                }
                if let categoryID = transaction.categoryID {
                    guard let category = categoryByID[categoryID] else {
                        throw BackupError.invalidPayload("Backup vsebuje transakcijo z neveljavno kategorijo.")
                    }
                    let expectedType = type == .income
                        ? CategoryType.income.rawValue
                        : CategoryType.expense.rawValue
                    guard category.typeRawValue == expectedType else {
                        throw BackupError.invalidPayload("Backup vsebuje transakcijo z napačno vrsto kategorije.")
                    }
                }
            }
        }

        for snapshot in payload.snapshots {
            guard let accountID = snapshot.accountID,
                  let account = accountByID[accountID] else {
                throw BackupError.invalidPayload("Backup vsebuje posnetek stanja brez veljavnega računa.")
            }
            guard isOnOrAfterAccountStart(snapshot.date, account: account) else {
                throw BackupError.invalidPayload("Backup vsebuje posnetek stanja pred začetnim datumom računa.")
            }
        }

        for recurring in recurringTransactions {
            guard let type = TransactionType(rawValue: recurring.typeRawValue) else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto ponavljajoče transakcije.")
            }
            guard RecurrenceFrequency(rawValue: recurring.frequencyRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano pogostost ponavljajoče transakcije.")
            }
            guard recurring.amount > 0 else {
                throw BackupError.invalidPayload("Backup vsebuje ponavljajočo transakcijo z neveljavnim zneskom.")
            }
            guard let accountID = recurring.accountID,
                  let account = accountByID[accountID] else {
                throw BackupError.invalidPayload("Backup vsebuje ponavljajočo transakcijo brez veljavnega računa.")
            }
            guard isOnOrAfterAccountStart(recurring.anchorDate, account: account),
                  isOnOrAfterAccountStart(recurring.nextDueDate, account: account),
                  startOfDay(recurring.nextDueDate) >= startOfDay(recurring.anchorDate) else {
                throw BackupError.invalidPayload("Backup vsebuje ponavljajočo transakcijo z neveljavnim razporedom.")
            }

            if let lastGeneratedDate = recurring.lastGeneratedDate {
                guard isOnOrAfterAccountStart(lastGeneratedDate, account: account),
                      startOfDay(lastGeneratedDate) < startOfDay(recurring.nextDueDate) else {
                    throw BackupError.invalidPayload("Backup vsebuje ponavljajočo transakcijo z neveljavnim zadnjim datumom.")
                }
            }

            switch type {
            case .transfer:
                guard recurring.categoryID == nil,
                      let transferAccountID = recurring.transferAccountID,
                      let transferAccount = accountByID[transferAccountID],
                      transferAccountID != accountID else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljaven ponavljajoč prenos.")
                }
                guard isOnOrAfterAccountStart(recurring.anchorDate, account: transferAccount),
                      isOnOrAfterAccountStart(recurring.nextDueDate, account: transferAccount) else {
                    throw BackupError.invalidPayload("Backup vsebuje ponavljajoč prenos pred začetnim datumom ciljnega računa.")
                }

            case .income, .expense:
                guard recurring.transferAccountID == nil else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno povezavo ponavljajoče transakcije z računom.")
                }
                guard let categoryID = recurring.categoryID,
                      let category = categoryByID[categoryID] else {
                    throw BackupError.invalidPayload("Backup vsebuje ponavljajočo transakcijo brez veljavne kategorije.")
                }
                let expectedType = type == .income
                    ? CategoryType.income.rawValue
                    : CategoryType.expense.rawValue
                guard category.typeRawValue == expectedType else {
                    throw BackupError.invalidPayload("Backup vsebuje ponavljajočo transakcijo z napačno vrsto kategorije.")
                }
            }
        }

        for goal in goals {
            guard !goal.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidPayload("Backup vsebuje cilj brez imena.")
            }
            guard !goal.icon.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidPayload("Backup vsebuje cilj brez ikone.")
            }
            guard GoalColor(rawValue: goal.colorRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano barvo cilja.")
            }
            guard goal.targetAmount > 0, goal.manualCurrentAmount >= 0 else {
                throw BackupError.invalidPayload("Backup vsebuje cilj z neveljavnim zneskom.")
            }
            guard normalizedCurrencyCode(goal.currencyCode) == baseCurrency else {
                throw BackupError.invalidPayload("Backup vsebuje finančne cilje v valuti, ki se ne ujema z osnovno valuto.")
            }
            guard let trackingMode = GoalTrackingMode(rawValue: goal.trackingModeRawValue) else {
                throw BackupError.invalidPayload("Backup vsebuje neznan način sledenja cilju.")
            }

            switch trackingMode {
            case .manual:
                guard goal.linkedAccountID == nil else {
                    throw BackupError.invalidPayload("Ročni cilj v backupu vsebuje neveljavno povezavo z računom.")
                }
            case .accountBalance:
                guard let accountID = goal.linkedAccountID,
                      accountByID[accountID] != nil else {
                    throw BackupError.invalidPayload("Backup vsebuje cilj brez veljavnega povezanega računa.")
                }
            }
        }

        for asset in assets {
            guard AssetType(rawValue: asset.typeRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto premoženja.")
            }
            guard !asset.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidPayload("Backup vsebuje premoženje brez imena.")
            }
            guard asset.currentValue >= 0,
                  asset.purchaseValue.map({ $0 >= 0 }) ?? true else {
                throw BackupError.invalidPayload("Backup vsebuje premoženje z neveljavno vrednostjo.")
            }
            guard normalizedCurrencyCode(asset.currencyCode) == baseCurrency else {
                throw BackupError.invalidPayload("Backup vsebuje premoženje v valuti, ki se ne ujema z osnovno valuto.")
            }
        }

        for liability in liabilities {
            guard LiabilityType(rawValue: liability.typeRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto obveznosti.")
            }
            guard !liability.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw BackupError.invalidPayload("Backup vsebuje obveznost brez imena.")
            }
            guard liability.currentBalance >= 0,
                  liability.originalAmount.map({ $0 >= 0 }) ?? true,
                  liability.interestRate.map({ $0 >= 0 }) ?? true,
                  liability.monthlyPayment.map({ $0 >= 0 }) ?? true else {
                throw BackupError.invalidPayload("Backup vsebuje obveznost z neveljavnim zneskom.")
            }
            guard normalizedCurrencyCode(liability.currencyCode) == baseCurrency else {
                throw BackupError.invalidPayload("Backup vsebuje obveznost v valuti, ki se ne ujema z osnovno valuto.")
            }
            if let startDate = liability.startDate, let maturityDate = liability.maturityDate {
                guard maturityDate >= startDate else {
                    throw BackupError.invalidPayload("Backup vsebuje obveznost z zapadlostjo pred začetnim datumom.")
                }
            }
        }


        for snapshot in assetValueSnapshots {
            guard snapshot.value >= 0,
                  ManualWealthSnapshotSource(rawValue: snapshot.sourceRawValue) != nil,
                  assetIDs.contains(snapshot.assetID) else {
                throw BackupError.invalidPayload("Backup vsebuje neveljavno zgodovinsko cenitev premoženja.")
            }
            guard snapshot.date <= payload.exportedAt else {
                throw BackupError.invalidPayload("Backup vsebuje cenitev premoženja v prihodnosti.")
            }
        }

        for snapshot in liabilityBalanceSnapshots {
            guard snapshot.balance >= 0,
                  ManualWealthSnapshotSource(rawValue: snapshot.sourceRawValue) != nil,
                  liabilityIDs.contains(snapshot.liabilityID) else {
                throw BackupError.invalidPayload("Backup vsebuje neveljavno zgodovinsko stanje obveznosti.")
            }
            guard snapshot.date <= payload.exportedAt else {
                throw BackupError.invalidPayload("Backup vsebuje stanje obveznosti v prihodnosti.")
            }
        }

        if payload.version >= 9 {
            let assetsWithHistory = Set(assetValueSnapshots.map(\.assetID))
            let liabilitiesWithHistory = Set(liabilityBalanceSnapshots.map(\.liabilityID))
            guard assetIDs.isSubset(of: assetsWithHistory),
                  liabilityIDs.isSubset(of: liabilitiesWithHistory) else {
                throw BackupError.invalidPayload("Backup V9 ne vsebuje začetne zgodovine za vse postavke premoženja in obveznosti.")
            }
        }


        for holding in holdings {
            guard HoldingType(rawValue: holding.typeRawValue) != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neznano vrsto investicije.")
            }
            guard !holding.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  holding.currentPrice > 0 else {
                throw BackupError.invalidPayload("Backup vsebuje investicijo brez veljavnega imena ali cene.")
            }
            guard normalizedCurrencyCode(holding.currencyCode) == baseCurrency else {
                throw BackupError.invalidPayload("Backup vsebuje investicijo v valuti, ki se ne ujema z osnovno valuto.")
            }
            if let accountID = holding.accountID {
                guard let account = accountByID[accountID],
                      account.typeRawValue == AccountType.investments.rawValue else {
                    throw BackupError.invalidPayload("Backup vsebuje investicijo z neveljavnim povezanim investicijskim računom.")
                }
            }
        }

        var priceSnapshotDatesByHolding: [UUID: Set<Date>] = [:]
        for snapshot in holdingPriceSnapshots {
            guard snapshot.price > 0,
                  HoldingPriceSnapshotSource(rawValue: snapshot.sourceRawValue) != nil,
                  holdingByID[snapshot.holdingID] != nil else {
                throw BackupError.invalidPayload("Backup vsebuje neveljavno zgodovinsko cenitev investicije.")
            }
            guard snapshot.date <= payload.exportedAt else {
                throw BackupError.invalidPayload("Backup vsebuje cenitev investicije v prihodnosti.")
            }

            var dates = priceSnapshotDatesByHolding[snapshot.holdingID, default: []]
            guard !dates.contains(snapshot.date) else {
                throw BackupError.invalidPayload("Backup vsebuje podvojeno cenitev investicije za isti datum.")
            }
            dates.insert(snapshot.date)
            priceSnapshotDatesByHolding[snapshot.holdingID] = dates
        }

        if payload.version >= 8 {
            let holdingsWithHistory = Set(holdingPriceSnapshots.map(\.holdingID))
            guard holdingIDs.isSubset(of: holdingsWithHistory) else {
                throw BackupError.invalidPayload("Backup V8 ne vsebuje začetne cenitve za vse investicije.")
            }
        }

        var investmentTransactionsByHolding: [UUID: [BackupInvestmentTransaction]] = [:]
        for transaction in investmentTransactions {
            guard let investmentType = InvestmentTransactionType(rawValue: transaction.typeRawValue),
                  transaction.quantity > 0,
                  transaction.pricePerUnit > 0,
                  transaction.fee >= 0 else {
                throw BackupError.invalidPayload("Backup vsebuje neveljavno investicijsko transakcijo.")
            }
            if investmentType == .sell,
               transaction.fee > transaction.quantity * transaction.pricePerUnit {
                throw BackupError.invalidPayload("Backup vsebuje prodajo z neveljavnim stroškom.")
            }
            guard holdingByID[transaction.holdingID] != nil else {
                throw BackupError.invalidPayload("Backup vsebuje investicijsko transakcijo brez veljavne pozicije.")
            }

            let settlementMode: InvestmentSettlementMode
            if let rawValue = transaction.settlementModeRawValue {
                guard let decodedMode = InvestmentSettlementMode(rawValue: rawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljaven način poravnave investicijske transakcije.")
                }
                settlementMode = decodedMode
            } else {
                // V6 transactions predate cash settlement and must remain cash-neutral.
                guard payload.version < 7 else {
                    throw BackupError.invalidPayload("Backup V7 ne vsebuje načina poravnave investicijske transakcije.")
                }
                settlementMode = .external
            }

            switch settlementMode {
            case .external:
                if payload.version >= 7, transaction.accountID != nil {
                    throw BackupError.invalidPayload("Backup vsebuje zunanjo investicijsko transakcijo z nepričakovanim računom.")
                }
            case .cashAccount:
                guard let accountID = transaction.accountID,
                      let account = accountByID[accountID],
                      account.typeRawValue == AccountType.investments.rawValue else {
                    throw BackupError.invalidPayload("Backup vsebuje investicijsko poravnavo brez veljavnega investicijskega računa.")
                }
                guard isOnOrAfterAccountStart(transaction.date, account: account) else {
                    throw BackupError.invalidPayload("Backup vsebuje investicijsko poravnavo pred začetnim datumom računa.")
                }
            }

            investmentTransactionsByHolding[transaction.holdingID, default: []].append(transaction)
        }

        for holding in holdings {
            let history = (investmentTransactionsByHolding[holding.id] ?? []).sorted(by: backupInvestmentTransactionSort)
            var quantity: Decimal = 0
            for transaction in history {
                switch InvestmentTransactionType(rawValue: transaction.typeRawValue) {
                case .buy:
                    quantity += transaction.quantity
                case .sell:
                    guard transaction.quantity <= quantity else {
                        throw BackupError.invalidPayload("Backup vsebuje prodajo, ki presega razpoložljivo količino investicije.")
                    }
                    quantity -= transaction.quantity
                case nil:
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno vrsto investicijske transakcije.")
                }
            }

            if holding.isArchived, quantity != 0 {
                throw BackupError.invalidPayload("Backup vsebuje arhivirano investicijo z odprto količino.")
            }
        }
    }

    static func preferredBaseCurrency(from payload: BackupPayload) -> String? {
        let candidate = payload.settings?.baseCurrency
            ?? payload.accounts.first?.currencyCode
            ?? payload.goals?.first?.currencyCode
            ?? payload.assets?.first?.currencyCode
            ?? payload.liabilities?.first?.currencyCode
            ?? payload.holdings?.first?.currencyCode

        guard let candidate else { return payload.version >= 4 ? nil : "EUR" }
        let normalized = normalizedCurrencyCode(candidate)
        return normalized.isEmpty ? nil : normalized
    }

    static func preferredDefaultAccountID(from payload: BackupPayload) -> UUID? {
        payload.settings?.defaultTransactionAccountID
    }

    @MainActor
    static func restore(payload: BackupPayload, context: ModelContext) throws {
        try validate(payload: payload)

        let wasAutosaveEnabled = context.autosaveEnabled
        context.autosaveEnabled = false
        defer { context.autosaveEnabled = wasAutosaveEnabled }

        // Commit any existing pending changes first, so rollback below always
        // returns to a fully persisted pre-restore state.
        if context.hasChanges {
            try context.save()
        }

        let oldTransactions = try context.fetch(FetchDescriptor<FinanceTransaction>())
        let oldSnapshots = try context.fetch(FetchDescriptor<BalanceSnapshot>())
        let oldRecurringTransactions = try context.fetch(FetchDescriptor<RecurringTransaction>())
        let oldGoals = try context.fetch(FetchDescriptor<FinancialGoal>())
        let oldAssets = try context.fetch(FetchDescriptor<Asset>())
        let oldLiabilities = try context.fetch(FetchDescriptor<Liability>())
        let oldHoldings = try context.fetch(FetchDescriptor<Holding>())
        let oldInvestmentTransactions = try context.fetch(FetchDescriptor<InvestmentTransaction>())
        let oldHoldingPriceSnapshots = try context.fetch(FetchDescriptor<HoldingPriceSnapshot>())
        let oldAssetValueSnapshots = try context.fetch(FetchDescriptor<AssetValueSnapshot>())
        let oldLiabilityBalanceSnapshots = try context.fetch(FetchDescriptor<LiabilityBalanceSnapshot>())
        let oldCategories = try context.fetch(FetchDescriptor<Category>())
        let oldAccounts = try context.fetch(FetchDescriptor<Account>())

        let oldTransactionMap = Dictionary(uniqueKeysWithValues: oldTransactions.map { ($0.id, $0) })
        let oldSnapshotMap = Dictionary(uniqueKeysWithValues: oldSnapshots.map { ($0.id, $0) })
        let oldRecurringTransactionMap = Dictionary(uniqueKeysWithValues: oldRecurringTransactions.map { ($0.id, $0) })
        let oldGoalMap = Dictionary(uniqueKeysWithValues: oldGoals.map { ($0.id, $0) })
        let oldAssetMap = Dictionary(uniqueKeysWithValues: oldAssets.map { ($0.id, $0) })
        let oldLiabilityMap = Dictionary(uniqueKeysWithValues: oldLiabilities.map { ($0.id, $0) })
        let oldHoldingMap = Dictionary(uniqueKeysWithValues: oldHoldings.map { ($0.id, $0) })
        let oldInvestmentTransactionMap = Dictionary(uniqueKeysWithValues: oldInvestmentTransactions.map { ($0.id, $0) })
        let oldHoldingPriceSnapshotMap = Dictionary(uniqueKeysWithValues: oldHoldingPriceSnapshots.map { ($0.id, $0) })
        let oldAssetValueSnapshotMap = Dictionary(uniqueKeysWithValues: oldAssetValueSnapshots.map { ($0.id, $0) })
        let oldLiabilityBalanceSnapshotMap = Dictionary(uniqueKeysWithValues: oldLiabilityBalanceSnapshots.map { ($0.id, $0) })
        let oldCategoryMap = Dictionary(uniqueKeysWithValues: oldCategories.map { ($0.id, $0) })
        let oldAccountMap = Dictionary(uniqueKeysWithValues: oldAccounts.map { ($0.id, $0) })

        do {
            var accountMap: [UUID: Account] = [:]
            for item in payload.accounts {
                guard let accountType = AccountType(rawValue: item.typeRawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neznano vrsto računa.")
                }

                let account: Account
                if let existing = oldAccountMap[item.id] {
                    existing.name = item.name
                    existing.type = accountType
                    existing.currencyCode = normalizedCurrencyCode(item.currencyCode)
                    existing.openingBalance = item.openingBalance
                    existing.createdAt = item.createdAt
                    existing.sortOrder = item.sortOrder
                    existing.isArchived = item.isArchived
                    account = existing
                } else {
                    account = Account(
                        id: item.id,
                        name: item.name,
                        type: accountType,
                        currencyCode: normalizedCurrencyCode(item.currencyCode),
                        openingBalance: item.openingBalance,
                        createdAt: item.createdAt,
                        sortOrder: item.sortOrder,
                        isArchived: item.isArchived
                    )
                    context.insert(account)
                }
                accountMap[item.id] = account
            }

            var categoryMap: [UUID: Category] = [:]
            for item in payload.categories {
                guard let categoryType = CategoryType(rawValue: item.typeRawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neznano vrsto kategorije.")
                }

                let category: Category
                if let existing = oldCategoryMap[item.id] {
                    existing.name = item.name
                    existing.icon = item.icon
                    existing.type = categoryType
                    existing.sortOrder = item.sortOrder
                    existing.isArchived = item.isArchived
                    existing.colorKey = item.colorKey
                    category = existing
                } else {
                    category = Category(
                        id: item.id,
                        name: item.name,
                        icon: item.icon,
                        type: categoryType,
                        sortOrder: item.sortOrder,
                        isArchived: item.isArchived,
                        colorKey: item.colorKey
                    )
                    context.insert(category)
                }
                categoryMap[item.id] = category
            }

            var assetMap: [UUID: Asset] = [:]
            for item in payload.assets ?? [] {
                guard let assetType = AssetType(rawValue: item.typeRawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno premoženje.")
                }

                let asset: Asset
                if let existing = oldAssetMap[item.id] {
                    existing.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.type = assetType
                    existing.currentValue = item.currentValue.magnitude
                    existing.purchaseValue = item.purchaseValue?.magnitude
                    existing.purchaseDate = item.purchaseDate
                    existing.valuationDate = item.valuationDate
                    existing.currencyCode = normalizedCurrencyCode(item.currencyCode)
                    existing.note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.isIncludedInNetWorth = item.isIncludedInNetWorth
                    existing.sortOrder = item.sortOrder
                    existing.isArchived = item.isArchived
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                    asset = existing
                } else {
                    asset = Asset(
                            id: item.id,
                            name: item.name,
                            type: assetType,
                            currentValue: item.currentValue,
                            purchaseValue: item.purchaseValue,
                            purchaseDate: item.purchaseDate,
                            valuationDate: item.valuationDate,
                            currencyCode: normalizedCurrencyCode(item.currencyCode),
                            note: item.note,
                            isIncludedInNetWorth: item.isIncludedInNetWorth,
                            sortOrder: item.sortOrder,
                            isArchived: item.isArchived,
                            createdAt: item.createdAt,
                            updatedAt: item.updatedAt
                        )
                    context.insert(asset)
                }
                assetMap[item.id] = asset
            }

            var liabilityMap: [UUID: Liability] = [:]
            for item in payload.liabilities ?? [] {
                guard let liabilityType = LiabilityType(rawValue: item.typeRawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno obveznost.")
                }

                let liability: Liability
                if let existing = oldLiabilityMap[item.id] {
                    existing.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.type = liabilityType
                    existing.currentBalance = item.currentBalance.magnitude
                    existing.originalAmount = item.originalAmount?.magnitude
                    existing.interestRate = item.interestRate?.magnitude
                    existing.monthlyPayment = item.monthlyPayment?.magnitude
                    existing.startDate = item.startDate
                    existing.maturityDate = item.maturityDate
                    existing.balanceDate = item.balanceDate
                    existing.currencyCode = normalizedCurrencyCode(item.currencyCode)
                    existing.note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.isIncludedInNetWorth = item.isIncludedInNetWorth
                    existing.sortOrder = item.sortOrder
                    existing.isArchived = item.isArchived
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                    liability = existing
                } else {
                    liability = Liability(
                            id: item.id,
                            name: item.name,
                            type: liabilityType,
                            currentBalance: item.currentBalance,
                            originalAmount: item.originalAmount,
                            interestRate: item.interestRate,
                            monthlyPayment: item.monthlyPayment,
                            startDate: item.startDate,
                            maturityDate: item.maturityDate,
                            balanceDate: item.balanceDate,
                            currencyCode: normalizedCurrencyCode(item.currencyCode),
                            note: item.note,
                            isIncludedInNetWorth: item.isIncludedInNetWorth,
                            sortOrder: item.sortOrder,
                            isArchived: item.isArchived,
                            createdAt: item.createdAt,
                            updatedAt: item.updatedAt
                        )
                    context.insert(liability)
                }
                liabilityMap[item.id] = liability
            }

            var holdingMap: [UUID: Holding] = [:]
            for item in payload.holdings ?? [] {
                guard let holdingType = HoldingType(rawValue: item.typeRawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno investicijo.")
                }

                let linkedAccount = item.accountID.flatMap { accountMap[$0] }
                let holding: Holding
                if let existing = oldHoldingMap[item.id] {
                    existing.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.symbol = item.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                    existing.type = holdingType
                    existing.currentPrice = item.currentPrice.magnitude
                    existing.priceUpdatedAt = item.priceUpdatedAt
                    existing.currencyCode = normalizedCurrencyCode(item.currencyCode)
                    existing.account = linkedAccount
                    existing.note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.isIncludedInNetWorth = item.isIncludedInNetWorth
                    existing.sortOrder = item.sortOrder
                    existing.isArchived = item.isArchived
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                    holding = existing
                } else {
                    holding = Holding(
                        id: item.id,
                        name: item.name,
                        symbol: item.symbol,
                        type: holdingType,
                        currentPrice: item.currentPrice,
                        priceUpdatedAt: item.priceUpdatedAt,
                        currencyCode: normalizedCurrencyCode(item.currencyCode),
                        account: linkedAccount,
                        note: item.note,
                        isIncludedInNetWorth: item.isIncludedInNetWorth,
                        sortOrder: item.sortOrder,
                        isArchived: item.isArchived,
                        createdAt: item.createdAt,
                        updatedAt: item.updatedAt
                    )
                    context.insert(holding)
                }
                holdingMap[item.id] = holding
            }

            for item in payload.investmentTransactions ?? [] {
                guard let transactionType = InvestmentTransactionType(rawValue: item.typeRawValue),
                      let holding = holdingMap[item.holdingID] else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno investicijsko transakcijo.")
                }

                let settlementMode = item.settlementModeRawValue
                    .flatMap(InvestmentSettlementMode.init(rawValue:)) ?? .external
                let settlementAccount = settlementMode == .cashAccount
                    ? item.accountID.flatMap { accountMap[$0] }
                    : nil

                if let existing = oldInvestmentTransactionMap[item.id] {
                    existing.type = transactionType
                    existing.quantity = item.quantity.magnitude
                    existing.pricePerUnit = item.pricePerUnit.magnitude
                    existing.fee = item.fee.magnitude
                    existing.date = item.date
                    existing.note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.holding = holding
                    existing.settlementMode = settlementMode
                    existing.account = settlementAccount
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                } else {
                    context.insert(
                        InvestmentTransaction(
                            id: item.id,
                            type: transactionType,
                            quantity: item.quantity,
                            pricePerUnit: item.pricePerUnit,
                            fee: item.fee,
                            date: item.date,
                            note: item.note,
                            holding: holding,
                            settlementMode: settlementMode,
                            account: settlementAccount,
                            createdAt: item.createdAt,
                            updatedAt: item.updatedAt
                        )
                    )
                }
            }

            var restoredPriceSnapshotIDs = Set<UUID>()
            if let backupPriceSnapshots = payload.holdingPriceSnapshots {
                for item in backupPriceSnapshots {
                    guard let holding = holdingMap[item.holdingID],
                          let source = HoldingPriceSnapshotSource(rawValue: item.sourceRawValue) else {
                        throw BackupError.invalidPayload("Backup vsebuje neveljavno zgodovinsko cenitev investicije.")
                    }

                    if let existing = oldHoldingPriceSnapshotMap[item.id] {
                        existing.price = item.price.magnitude
                        existing.date = item.date
                        existing.source = source
                        existing.holding = holding
                        existing.createdAt = item.createdAt
                        existing.updatedAt = item.updatedAt
                    } else {
                        context.insert(
                            HoldingPriceSnapshot(
                                id: item.id,
                                price: item.price,
                                date: item.date,
                                source: source,
                                holding: holding,
                                createdAt: item.createdAt,
                                updatedAt: item.updatedAt
                            )
                        )
                    }
                    restoredPriceSnapshotIDs.insert(item.id)
                }
            } else {
                // V1-V7 backups predate explicit price history. Restore one
                // baseline observation from each holding's current valuation.
                for holding in holdingMap.values where holding.currentPrice > 0 {
                    let snapshot = HoldingPriceSnapshot(
                        price: holding.currentPrice,
                        date: holding.priceUpdatedAt,
                        source: .baseline,
                        holding: holding
                    )
                    context.insert(snapshot)
                    restoredPriceSnapshotIDs.insert(snapshot.id)
                }
            }

            var restoredAssetValueSnapshotIDs = Set<UUID>()
            if let backupSnapshots = payload.assetValueSnapshots {
                for item in backupSnapshots {
                    guard let asset = assetMap[item.assetID],
                          let source = ManualWealthSnapshotSource(rawValue: item.sourceRawValue) else {
                        throw BackupError.invalidPayload("Backup vsebuje neveljavno zgodovinsko cenitev premoženja.")
                    }

                    if let existing = oldAssetValueSnapshotMap[item.id] {
                        existing.value = item.value.magnitude
                        existing.date = item.date
                        existing.source = source
                        existing.note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                        existing.asset = asset
                        existing.createdAt = item.createdAt
                        existing.updatedAt = item.updatedAt
                    } else {
                        context.insert(
                            AssetValueSnapshot(
                                id: item.id,
                                value: item.value,
                                date: item.date,
                                source: source,
                                note: item.note,
                                asset: asset,
                                createdAt: item.createdAt,
                                updatedAt: item.updatedAt
                            )
                        )
                    }
                    restoredAssetValueSnapshotIDs.insert(item.id)
                }
            } else {
                // V1-V8 backups predate explicit manual wealth history.
                for asset in assetMap.values {
                    let baseline = AssetValueSnapshot(
                        value: asset.currentValue,
                        date: asset.valuationDate,
                        source: .baseline,
                        asset: asset,
                        createdAt: asset.createdAt,
                        updatedAt: asset.updatedAt
                    )
                    context.insert(baseline)
                    restoredAssetValueSnapshotIDs.insert(baseline.id)

                    if asset.isArchived {
                        let archived = AssetValueSnapshot(
                            value: 0,
                            date: asset.updatedAt,
                            source: .archived,
                            asset: asset,
                            createdAt: asset.updatedAt,
                            updatedAt: asset.updatedAt
                        )
                        context.insert(archived)
                        restoredAssetValueSnapshotIDs.insert(archived.id)
                    }
                }
            }

            var restoredLiabilityBalanceSnapshotIDs = Set<UUID>()
            if let backupSnapshots = payload.liabilityBalanceSnapshots {
                for item in backupSnapshots {
                    guard let liability = liabilityMap[item.liabilityID],
                          let source = ManualWealthSnapshotSource(rawValue: item.sourceRawValue) else {
                        throw BackupError.invalidPayload("Backup vsebuje neveljavno zgodovinsko stanje obveznosti.")
                    }

                    if let existing = oldLiabilityBalanceSnapshotMap[item.id] {
                        existing.balance = item.balance.magnitude
                        existing.date = item.date
                        existing.source = source
                        existing.note = item.note.trimmingCharacters(in: .whitespacesAndNewlines)
                        existing.liability = liability
                        existing.createdAt = item.createdAt
                        existing.updatedAt = item.updatedAt
                    } else {
                        context.insert(
                            LiabilityBalanceSnapshot(
                                id: item.id,
                                balance: item.balance,
                                date: item.date,
                                source: source,
                                note: item.note,
                                liability: liability,
                                createdAt: item.createdAt,
                                updatedAt: item.updatedAt
                            )
                        )
                    }
                    restoredLiabilityBalanceSnapshotIDs.insert(item.id)
                }
            } else {
                for liability in liabilityMap.values {
                    let baseline = LiabilityBalanceSnapshot(
                        balance: liability.currentBalance,
                        date: liability.balanceDate,
                        source: .baseline,
                        liability: liability,
                        createdAt: liability.createdAt,
                        updatedAt: liability.updatedAt
                    )
                    context.insert(baseline)
                    restoredLiabilityBalanceSnapshotIDs.insert(baseline.id)

                    if liability.isArchived {
                        let archived = LiabilityBalanceSnapshot(
                            balance: 0,
                            date: liability.updatedAt,
                            source: .archived,
                            liability: liability,
                            createdAt: liability.updatedAt,
                            updatedAt: liability.updatedAt
                        )
                        context.insert(archived)
                        restoredLiabilityBalanceSnapshotIDs.insert(archived.id)
                    }
                }
            }

            for item in payload.goals ?? [] {
                guard let color = GoalColor(rawValue: item.colorRawValue),
                      let trackingMode = GoalTrackingMode(rawValue: item.trackingModeRawValue) else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljaven finančni cilj.")
                }

                let linkedAccount = item.linkedAccountID.flatMap { accountMap[$0] }

                if let existing = oldGoalMap[item.id] {
                    existing.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    existing.icon = item.icon
                    existing.color = color
                    existing.targetAmount = item.targetAmount.magnitude
                    existing.manualCurrentAmount = item.manualCurrentAmount.magnitude
                    existing.currencyCode = normalizedCurrencyCode(item.currencyCode)
                    existing.trackingMode = trackingMode
                    existing.linkedAccount = trackingMode == .accountBalance ? linkedAccount : nil
                    existing.targetDate = item.targetDate
                    existing.sortOrder = item.sortOrder
                    existing.isArchived = item.isArchived
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                } else {
                    context.insert(
                        FinancialGoal(
                            id: item.id,
                            name: item.name,
                            icon: item.icon,
                            color: color,
                            targetAmount: item.targetAmount,
                            manualCurrentAmount: item.manualCurrentAmount,
                            currencyCode: normalizedCurrencyCode(item.currencyCode),
                            trackingMode: trackingMode,
                            targetDate: item.targetDate,
                            sortOrder: item.sortOrder,
                            isArchived: item.isArchived,
                            linkedAccount: trackingMode == .accountBalance ? linkedAccount : nil,
                            createdAt: item.createdAt,
                            updatedAt: item.updatedAt
                        )
                    )
                }
            }

            for item in payload.recurringTransactions ?? [] {
                guard let transactionType = TransactionType(rawValue: item.typeRawValue),
                      let frequency = RecurrenceFrequency(rawValue: item.frequencyRawValue),
                      let accountID = item.accountID,
                      let account = accountMap[accountID] else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno ponavljajočo transakcijo.")
                }

                let transferAccount = item.transferAccountID.flatMap { accountMap[$0] }
                let category = item.categoryID.flatMap { categoryMap[$0] }

                if let existing = oldRecurringTransactionMap[item.id] {
                    existing.type = transactionType
                    existing.amount = item.amount.magnitude
                    existing.note = item.note
                    existing.frequency = frequency
                    existing.anchorDate = item.anchorDate
                    existing.nextDueDate = item.nextDueDate
                    existing.lastGeneratedDate = item.lastGeneratedDate
                    existing.isActive = item.isActive
                    existing.account = account
                    existing.transferAccount = transferAccount
                    existing.category = category
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                } else {
                    context.insert(
                        RecurringTransaction(
                            id: item.id,
                            type: transactionType,
                            amount: item.amount,
                            note: item.note,
                            frequency: frequency,
                            anchorDate: item.anchorDate,
                            nextDueDate: item.nextDueDate,
                            lastGeneratedDate: item.lastGeneratedDate,
                            isActive: item.isActive,
                            account: account,
                            transferAccount: transferAccount,
                            category: category,
                            createdAt: item.createdAt,
                            updatedAt: item.updatedAt
                        )
                    )
                }
            }

            for item in payload.transactions {
                guard let transactionType = TransactionType(rawValue: item.typeRawValue),
                      let accountID = item.accountID,
                      let account = accountMap[accountID] else {
                    throw BackupError.invalidPayload("Backup vsebuje neveljavno transakcijo.")
                }

                let transferAccount = item.transferAccountID.flatMap { accountMap[$0] }
                let category = item.categoryID.flatMap { categoryMap[$0] }

                if let existing = oldTransactionMap[item.id] {
                    existing.type = transactionType
                    existing.amount = item.amount.magnitude
                    existing.date = item.date
                    existing.note = item.note
                    existing.account = account
                    existing.transferAccount = transferAccount
                    existing.category = category
                    existing.createdAt = item.createdAt
                    existing.updatedAt = item.updatedAt
                } else {
                    context.insert(
                        FinanceTransaction(
                            id: item.id,
                            type: transactionType,
                            amount: item.amount,
                            date: item.date,
                            note: item.note,
                            account: account,
                            transferAccount: transferAccount,
                            category: category,
                            createdAt: item.createdAt,
                            updatedAt: item.updatedAt
                        )
                    )
                }
            }

            for item in payload.snapshots {
                let account = item.accountID.flatMap { accountMap[$0] }
                if let existing = oldSnapshotMap[item.id] {
                    existing.account = account
                    existing.date = item.date
                    existing.balance = item.balance
                } else {
                    context.insert(
                        BalanceSnapshot(
                            id: item.id,
                            account: account,
                            date: item.date,
                            balance: item.balance
                        )
                    )
                }
            }

            let transactionIDs = Set(payload.transactions.map(\.id))
            let snapshotIDs = Set(payload.snapshots.map(\.id))
            let recurringTransactionIDs = Set((payload.recurringTransactions ?? []).map(\.id))
            let goalIDs = Set((payload.goals ?? []).map(\.id))
            let assetIDs = Set((payload.assets ?? []).map(\.id))
            let liabilityIDs = Set((payload.liabilities ?? []).map(\.id))
            let holdingIDs = Set((payload.holdings ?? []).map(\.id))
            let investmentTransactionIDs = Set((payload.investmentTransactions ?? []).map(\.id))
            let holdingPriceSnapshotIDs = restoredPriceSnapshotIDs
            let assetValueSnapshotIDs = restoredAssetValueSnapshotIDs
            let liabilityBalanceSnapshotIDs = restoredLiabilityBalanceSnapshotIDs
            let categoryIDs = Set(payload.categories.map(\.id))
            let accountIDs = Set(payload.accounts.map(\.id))

            for item in oldTransactions where !transactionIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldSnapshots where !snapshotIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldRecurringTransactions where !recurringTransactionIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldGoals where !goalIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldAssets where !assetIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldLiabilities where !liabilityIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldInvestmentTransactions where !investmentTransactionIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldHoldingPriceSnapshots where !holdingPriceSnapshotIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldAssetValueSnapshots where !assetValueSnapshotIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldLiabilityBalanceSnapshots where !liabilityBalanceSnapshotIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldHoldings where !holdingIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldCategories where !categoryIDs.contains(item.id) {
                context.delete(item)
            }
            for item in oldAccounts where !accountIDs.contains(item.id) {
                context.delete(item)
            }

            // One persistence boundary: a failed save can be rolled back to the
            // exact committed state that existed before restore started.
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private static func backupInvestmentTransactionSort(
        _ lhs: BackupInvestmentTransaction,
        _ rhs: BackupInvestmentTransaction
    ) -> Bool {
        if lhs.date != rhs.date { return lhs.date < rhs.date }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func normalizedCurrencyCode(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    private static func startOfDay(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    private static func isOnOrAfterAccountStart(
        _ date: Date,
        account: BackupAccount
    ) -> Bool {
        startOfDay(date) >= startOfDay(account.createdAt)
    }

    private static func encodePayload(_ payload: BackupPayload) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    private static func makeAuthenticatedMetadata(iterations: Int) -> Data {
        Data(
            "\(envelopeFormat)|\(envelopeVersion)|\(cipherName)|\(kdfName)|\(iterations)".utf8
        )
    }

    private static func secureRandomData(count: Int) throws -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = bytes.withUnsafeMutableBytes { buffer in
            guard let baseAddress = buffer.baseAddress else { return errSecParam }
            return SecRandomCopyBytes(kSecRandomDefault, count, baseAddress)
        }

        guard status == errSecSuccess else {
            throw BackupError.randomGenerationFailed
        }
        return Data(bytes)
    }

    /// PBKDF2-HMAC-SHA256 (RFC 8018) implemented with CryptoKit HMAC primitives.
    /// The envelope stores the iteration count so future versions can raise it
    /// while remaining able to restore existing backups.
    private static func deriveKey(
        password: String,
        salt: Data,
        iterations: Int,
        keyByteCount: Int
    ) throws -> SymmetricKey {
        guard iterations > 0, keyByteCount > 0 else {
            throw BackupError.invalidEncryptedBackup
        }

        let passwordKey = SymmetricKey(data: Data(password.utf8))
        let hashByteCount = SHA256.byteCount
        let blockCount = Int(ceil(Double(keyByteCount) / Double(hashByteCount)))
        var derivedBytes = [UInt8]()
        derivedBytes.reserveCapacity(blockCount * hashByteCount)

        for blockIndex in 1...blockCount {
            var blockData = salt
            var index = UInt32(blockIndex).bigEndian
            withUnsafeBytes(of: &index) { rawBuffer in
                blockData.append(contentsOf: rawBuffer)
            }

            var u = Array(HMAC<SHA256>.authenticationCode(for: blockData, using: passwordKey))
            var blockResult = u

            if iterations > 1 {
                for _ in 1..<iterations {
                    u = Array(
                        HMAC<SHA256>.authenticationCode(
                            for: Data(u),
                            using: passwordKey
                        )
                    )
                    for byteIndex in blockResult.indices {
                        blockResult[byteIndex] ^= u[byteIndex]
                    }
                }
            }

            derivedBytes.append(contentsOf: blockResult)
        }

        return SymmetricKey(data: Data(derivedBytes.prefix(keyByteCount)))
    }
}

enum BackupError: LocalizedError {
    case passwordTooShort
    case unsupportedVersion
    case unsupportedEncryptedBackupVersion
    case unsupportedEncryptionScheme
    case invalidEncryptedBackup
    case invalidDecryptedPayload
    case invalidPasswordOrCorruptedBackup
    case randomGenerationFailed
    case encryptionFailed
    case invalidPayload(String)

    var errorDescription: String? {
        switch self {
        case .passwordTooShort:
            "Geslo za backup mora imeti vsaj \(BackupService.minimumBackupPasswordLength) znakov."
        case .unsupportedVersion:
            "Ta različica podatkov v backupu ni podprta."
        case .unsupportedEncryptedBackupVersion:
            "Ta različica šifrirane backup datoteke ni podprta."
        case .unsupportedEncryptionScheme:
            "Način šifriranja te backup datoteke ni podprt."
        case .invalidEncryptedBackup:
            "Izbrana datoteka ni veljaven šifriran My Finance backup."
        case .invalidDecryptedPayload:
            "Backup je bil dešifriran, vendar njegova vsebina ni veljavna."
        case .invalidPasswordOrCorruptedBackup:
            "Geslo ni pravilno ali pa je backup datoteka poškodovana."
        case .randomGenerationFailed:
            "Ni bilo mogoče varno ustvariti naključnih podatkov za šifriranje."
        case .encryptionFailed:
            "Backupa ni bilo mogoče šifrirati."
        case .invalidPayload(let reason):
            reason
        }
    }
}
