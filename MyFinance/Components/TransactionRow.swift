import SwiftUI

struct TransactionRow: View {
    let transaction: FinanceTransaction
    var contextAccount: Account? = nil

    private var title: String {
        if transaction.type == .transfer {
            let from = transaction.account?.name ?? "Račun"
            let to = transaction.transferAccount?.name ?? "Račun"
            return "\(from) → \(to)"
        }
        return transaction.category?.name ?? transaction.type.title
    }

    private var subtitle: String {
        if !transaction.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return transaction.note
        }
        return transaction.account?.name ?? "Brez računa"
    }

    private var signedAmount: Decimal? {
        switch transaction.type {
        case .income:
            return transaction.amount
        case .expense:
            return -transaction.amount
        case .transfer:
            guard let contextAccount else { return nil }
            if transaction.account?.id == contextAccount.id { return -transaction.amount }
            if transaction.transferAccount?.id == contextAccount.id { return transaction.amount }
            return nil
        }
    }

    private var currencyCode: String {
        contextAccount?.currencyCode ?? transaction.account?.currencyCode ?? "EUR"
    }

    private var accent: Color {
        if let category = transaction.category {
            return category.displayColor
        }

        if transaction.type == .transfer, let contextAccount {
            return contextAccount.displayColor
        }

        return transaction.account?.displayColor ?? Color.gray
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryIconBadge(
                systemImage: transaction.category?.icon ?? transaction.type.systemImage,
                color: accent,
                size: 38,
                cornerRadius: 11,
                font: .headline
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                if let signedAmount {
                    Text(MoneyFormatter.signedString(signedAmount, currencyCode: currencyCode))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(signedAmount < 0 ? Color.red : Color.green)
                } else {
                    Text(MoneyFormatter.string(transaction.amount, currencyCode: currencyCode))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.teal)
                }

                Text(transaction.date, format: .dateTime.day().month(.abbreviated))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
