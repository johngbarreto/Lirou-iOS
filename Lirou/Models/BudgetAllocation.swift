import Foundation

/// Pure helpers for percentage splits and minor-unit allocation.
enum BudgetAllocation {
  static let defaultSplit = Split(needsPercent: 50, wantsPercent: 30, savingsPercent: 20)

  static let needsName = "Essentials"
  static let wantsName = "Extras"
  static let savingsName = "Savings"

  struct CategoryPresentation: Equatable, Sendable {
    var title: String
    var detail: String
    var actionTitle: String
  }

  /// User-facing copy. Older months may still store the previous names.
  static func presentation(for storedName: String) -> CategoryPresentation {
    switch storedName {
    case needsName, "Needs":
      CategoryPresentation(
        title: "Essentials",
        detail: "Rent, food, and bills",
        actionTitle: "Add expense"
      )
    case wantsName, "Wants":
      CategoryPresentation(
        title: "Extras",
        detail: "Eating out, fun, and shopping",
        actionTitle: "Add expense"
      )
    case savingsName, "Savings":
      CategoryPresentation(
        title: "Savings",
        detail: "Money you keep this month",
        actionTitle: "Set aside"
      )
    default:
      CategoryPresentation(title: storedName, detail: "", actionTitle: "Add expense")
    }
  }

  struct Split: Equatable, Sendable {
    var needsPercent: Int
    var wantsPercent: Int
    var savingsPercent: Int

    var total: Int { needsPercent + wantsPercent + savingsPercent }

    var isValid: Bool {
      needsPercent >= 0
        && wantsPercent >= 0
        && savingsPercent >= 0
        && total == 100
    }
  }

  struct Amounts: Equatable, Sendable {
    var needsCents: Int64
    var wantsCents: Int64
    var savingsCents: Int64

    var totalCents: Int64 { needsCents + wantsCents + savingsCents }
  }

  enum Error: Swift.Error, Equatable, LocalizedError {
    case invalidSplit(Split)
    case negativeIncome

    var errorDescription: String? {
      switch self {
      case .invalidSplit(let split):
        "Category percentages must be non-negative and sum to 100 (got \(split.total))."
      case .negativeIncome:
        "Income cannot be negative."
      }
    }
  }

  /// Allocates income into three buckets. Needs and Wants use truncating division;
  /// Savings receives the remainder so the three amounts always equal `incomeCents`.
  static func allocate(incomeCents: Int64, split: Split) throws -> Amounts {
    guard incomeCents >= 0 else { throw Error.negativeIncome }
    guard split.isValid else { throw Error.invalidSplit(split) }

    let needsCents = incomeCents * Int64(split.needsPercent) / 100
    let wantsCents = incomeCents * Int64(split.wantsPercent) / 100
    let savingsCents = incomeCents - needsCents - wantsCents

    return Amounts(
      needsCents: needsCents,
      wantsCents: wantsCents,
      savingsCents: savingsCents
    )
  }

  static func defaultCurrencyCode(locale: Locale = .current) -> String {
    locale.currency?.identifier ?? "USD"
  }

  static func startOfMonth(for date: Date, calendar: Calendar = .current) -> Date {
    let components = calendar.dateComponents([.year, .month], from: date)
    return calendar.date(from: components) ?? date
  }
}
