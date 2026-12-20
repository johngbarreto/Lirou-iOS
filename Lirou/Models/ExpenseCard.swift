import Foundation
import SwiftData

/// Which account paid. Separate from a budget and from a purchase category such as Market.
@Model
final class ExpenseCard {
  @Attribute(.unique) var id: UUID
  var name: String
  var colorHex: String
  var sortOrder: Int

  @Relationship(deleteRule: .nullify, inverse: \Expense.card)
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
