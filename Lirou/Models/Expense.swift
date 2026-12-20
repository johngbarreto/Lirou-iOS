import Foundation
import SwiftData

enum ExpenseSource: String, Codable, Sendable, CaseIterable {
  case manual
  case voice
}

@Model
final class Expense {
  @Attribute(.unique) var id: UUID
  var amountCents: Int64
  var date: Date
  var note: String
  var sourceRaw: String
  var transcript: String?
  var createdAt: Date

  var category: BudgetCategory?
  var expenseCategory: ExpenseCategory?
  var card: ExpenseCard?

  init(
    id: UUID = UUID(),
    amountCents: Int64,
    date: Date = .now,
    note: String = "",
    source: ExpenseSource = .manual,
    transcript: String? = nil,
    createdAt: Date = .now,
    category: BudgetCategory? = nil,
    expenseCategory: ExpenseCategory? = nil,
    card: ExpenseCard? = nil
  ) {
    self.id = id
    self.amountCents = amountCents
    self.date = date
    self.note = note
    self.sourceRaw = source.rawValue
    self.transcript = transcript
    self.createdAt = createdAt
    self.category = category
    self.expenseCategory = expenseCategory
    self.card = card
  }

  var source: ExpenseSource {
    get { ExpenseSource(rawValue: sourceRaw) ?? .manual }
    set { sourceRaw = newValue.rawValue }
  }
}
