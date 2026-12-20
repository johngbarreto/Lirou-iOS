import Foundation
import SwiftData

@Model
final class MonthlyBudget {
  @Attribute(.unique) var id: UUID
  var monthStart: Date
  var incomeCents: Int64
  var needsPercent: Int
  var wantsPercent: Int
  var savingsPercent: Int
  /// ISO 4217 currency code captured at setup (e.g. "USD", "BRL").
  var currencyCode: String
  var createdAt: Date
  var updatedAt: Date

  @Relationship(deleteRule: .cascade, inverse: \BudgetCategory.monthlyBudget)
  var categories: [BudgetCategory] = []

  init(
    id: UUID = UUID(),
    monthStart: Date,
    incomeCents: Int64,
    needsPercent: Int = BudgetAllocation.defaultSplit.needsPercent,
    wantsPercent: Int = BudgetAllocation.defaultSplit.wantsPercent,
    savingsPercent: Int = BudgetAllocation.defaultSplit.savingsPercent,
    currencyCode: String,
    createdAt: Date = .now,
    updatedAt: Date = .now
  ) {
    self.id = id
    self.monthStart = monthStart
    self.incomeCents = incomeCents
    self.needsPercent = needsPercent
    self.wantsPercent = wantsPercent
    self.savingsPercent = savingsPercent
    self.currencyCode = currencyCode
    self.createdAt = createdAt
    self.updatedAt = updatedAt
  }
}
