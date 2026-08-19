import Foundation

extension Decimal {
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

enum MoneyFormatter {
    static func string(_ amount: Decimal, currencyCode: String = "EUR") -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.locale = .current
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? "\(amount) \(currencyCode)"
    }

    static func signedString(_ amount: Decimal, currencyCode: String = "EUR") -> String {
        let prefix = amount > 0 ? "+" : ""
        return prefix + string(amount, currencyCode: currencyCode)
    }
}
