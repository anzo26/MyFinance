import Foundation

extension Decimal {
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

enum MoneyFormatter {
    static func string(_ amount: Decimal, currencyCode: String = "EUR") -> String {
        let normalized = normalizedDisplayAmount(amount)
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.locale = .current
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSDecimalNumber(decimal: normalized)) ?? "\(normalized) \(currencyCode)"
    }

    static func signedString(_ amount: Decimal, currencyCode: String = "EUR") -> String {
        let normalized = normalizedDisplayAmount(amount)
        let prefix = normalized > 0 ? "+" : ""
        return prefix + string(normalized, currencyCode: currencyCode)
    }

    private static func normalizedDisplayAmount(_ amount: Decimal) -> Decimal {
        var source = amount
        var rounded = Decimal.zero
        NSDecimalRound(&rounded, &source, 2, .plain)
        return rounded == 0 ? 0 : rounded
    }
}
