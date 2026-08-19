import SwiftUI

struct CategoryIconBadge: View {
    let systemImage: String
    let color: Color
    var size: CGFloat = 34
    var cornerRadius: CGFloat = 10
    var font: Font = .subheadline.weight(.semibold)

    var body: some View {
        Image(systemName: systemImage)
            .font(font)
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(
                color.opacity(0.12),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
    }
}

struct AccountTypeIconBadge: View {
    let type: AccountType
    var size: CGFloat = 34
    var cornerRadius: CGFloat = 10
    var font: Font = .subheadline.weight(.semibold)

    var body: some View {
        CategoryIconBadge(
            systemImage: type.systemImage,
            color: type.displayColor,
            size: size,
            cornerRadius: cornerRadius,
            font: font
        )
    }
}

struct AccountIconBadge: View {
    let account: Account
    var size: CGFloat = 34
    var cornerRadius: CGFloat = 10
    var font: Font = .subheadline.weight(.semibold)

    var body: some View {
        AccountTypeIconBadge(
            type: account.type,
            size: size,
            cornerRadius: cornerRadius,
            font: font
        )
    }
}

struct AccountSelectionRow: View {
    let account: Account
    var isSelected = false

    var body: some View {
        HStack(spacing: 12) {
            AccountIconBadge(
                account: account,
                size: 38,
                cornerRadius: 11
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(account.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(account.type.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(account.displayColor)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            account.displayColor.opacity(isSelected ? 0.10 : 0.001),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }
}

struct AccountTypeSelectionRow: View {
    let type: AccountType
    var isSelected = false

    var body: some View {
        HStack(spacing: 12) {
            AccountTypeIconBadge(
                type: type,
                size: 38,
                cornerRadius: 11
            )

            Text(type.title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)

            Spacer(minLength: 12)

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(type.displayColor)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            type.displayColor.opacity(isSelected ? 0.10 : 0.001),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }
}
