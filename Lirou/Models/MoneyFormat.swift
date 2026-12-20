import Foundation

enum MoneyFormat {
  /// Formats integer minor units (cents) with the budget's ISO currency code.
  static func string(cents: Int64, currencyCode: String, locale: Locale = .current) -> String {
    let amount = Decimal(cents) / 100
    return amount.formatted(.currency(code: currencyCode).locale(locale))
  }

  /// Decimal text for the amount field. Uses the same locale as `cents(from:)`.
  static func editString(cents: Int64, locale: Locale = .current) -> String {
    let amount = Decimal(cents) / 100
    let formatter = NumberFormatter()
    formatter.locale = locale
    formatter.numberStyle = .decimal
    formatter.minimumFractionDigits = 2
    formatter.maximumFractionDigits = 2
    return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? "0.00"
  }

  /// Parses a decimal amount into integer cents. Returns nil for empty, unparsable, or non-positive input.
  static func cents(from text: String, locale: Locale = .current) -> Int64? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }

    let formatter = NumberFormatter()
    formatter.locale = locale
    formatter.numberStyle = .decimal
    formatter.generatesDecimalNumbers = true
    guard let number = formatter.number(from: trimmed) as? NSDecimalNumber else { return nil }

    var value = number.decimalValue * 100
    var rounded = Decimal()
    NSDecimalRound(&rounded, &value, 0, .plain)
    guard rounded > 0, rounded <= Decimal(Int64.max) else { return nil }
    return NSDecimalNumber(decimal: rounded).int64Value
  }
}
