import Foundation
import SwiftData

@Model
final class ExpenseCategory {
  @Attribute(.unique) var id: UUID
  var name: String
  var colorHex: String
  var sortOrder: Int

  @Relationship(deleteRule: .nullify, inverse: \Expense.expenseCategory)
  var expenses: [Expense] = []

  init(
    id: UUID = UUID(),
    name: String,
    colorHex: String,
    sortOrder: Int
  ) {
    self.id = id
    self.name = name
    self.colorHex = colorHex
    self.sortOrder = sortOrder
  }
}
