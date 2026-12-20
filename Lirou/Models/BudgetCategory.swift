import Foundation
import SwiftData

@Model
final class BudgetCategory {
  @Attribute(.unique) var id: UUID
  var name: String
  var allocatedCents: Int64
  var sortOrder: Int

  var monthlyBudget: MonthlyBudget?

  @Relationship(deleteRule: .cascade, inverse: \Expense.category)
  var expenses: [Expense] = []

  init(
    id: UUID = UUID(),
    name: String,
    allocatedCents: Int64,
    sortOrder: Int,
    monthlyBudget: MonthlyBudget? = nil
  ) {
    self.id = id
    self.name = name
    self.allocatedCents = allocatedCents
    self.sortOrder = sortOrder
    self.monthlyBudget = monthlyBudget
  }

  var spentCents: Int64 {
    expenses.reduce(0) { $0 + $1.amountCents }
  }

  var remainingCents: Int64 {
    allocatedCents - spentCents
  }
}
